#!/bin/bash
# Repack a Redmi Note 3 (kenzo) Android boot.img with a new kernel using magiskboot.
#
# Usage:
#   scripts/repack_kenzo_boot.sh STOCK_BOOT_IMG NEW_KERNEL_Image.gz OUT_BOOT_IMG
#   scripts/repack_kenzo_boot.sh --selftest
#
# How DTB handling works:
#   1. Unpacks STOCK_BOOT_IMG with `magiskboot unpack -n -h`, preserving all header
#      parameters (pagesize, base, offsets, cmdline, os_version/patch_level, name)
#      and non-kernel sections (ramdisk.cpio, dtb, second, extra, recovery_dtbo).
#   2. Detects whether the stock kernel has an appended DTB (FDT magic 0xd00dfeed
#      after the gzipped kernel, which magiskboot splits into `kernel_dtb`).
#   3. If stock has NO appended DTB:
#      - Keeps any stock `dtb` / `second` DT section as-is.
#      - Rejects NEW_KERNEL if NEW_KERNEL itself has an appended FDT (0xd00dfeed).
#   4. If stock HAS an appended DTB (`kernel_dtb`):
#      - If NEW_KERNEL is kernel-only (no 0xd00dfeed, e.g. out/kenzo/patched/Image.gz):
#        replaces `kernel` only and keeps the stock `kernel_dtb` (the phone's DTB).
#      - If NEW_KERNEL explicitly has an appended DTB (0xd00dfeed present, e.g.
#        Image.gz-dtb passed by caller): splits it with `magiskboot split -n`
#        so both `kernel` and `kernel_dtb` come from NEW_KERNEL. Never auto-uses
#        out/kenzo/patched/Image.gz-dtb unless the caller explicitly passes it.
#   5. Verifies output size <= BOARD_BOOTIMAGE_PARTITION_SIZE (67108864 bytes /
#      64 MiB, verified from TeamWin/android_device_xiaomi_kenzo BoardConfig.mk).

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MAGISKBOOT="${MAGISKBOOT:-$HOME/k3/bin/magiskboot}"
# Verified in TeamWin/android_device_xiaomi_kenzo (BoardConfig.mk, twrp & android-6.0)
BOOT_PARTITION_SIZE=67108864

usage() {
  cat <<'EOF'
Usage:
  repack_kenzo_boot.sh STOCK_BOOT_IMG NEW_KERNEL_Image.gz OUT_BOOT_IMG
  repack_kenzo_boot.sh --selftest
EOF
}

die() {
  echo "ERROR: $*" >&2
  exit 1
}

require_tools() {
  [[ -x "$MAGISKBOOT" ]] || die "magiskboot not found or not executable at: $MAGISKBOOT"
  command -v python3 >/dev/null 2>&1 || die "python3 is required"
  command -v sha256sum >/dev/null 2>&1 || die "sha256sum is required"
}

abs_path() {
  python3 -c 'import os, sys; print(os.path.abspath(sys.argv[1]))' "$1"
}

has_fdt_magic() {
  python3 -c '
import sys
with open(sys.argv[1], "rb") as f:
    data = f.read()
sys.exit(0 if data.find(b"\xd0\x0d\xfe\xed") != -1 else 1)
' "$1"
}

print_boot_info() {
  local label="$1"
  local img="$2"
  python3 - "$label" "$img" <<'PY'
import hashlib, math, struct, sys

label, path = sys.argv[1], sys.argv[2]
with open(path, "rb") as f:
    data = f.read()

if len(data) < 1632 or data[:8] != b"ANDROID!":
    print(f"[{label}] {path}: NOT a standard ANDROID! boot image (size={len(data)})")
    sys.exit(1)

(k_sz, k_addr, r_sz, r_addr, s_sz, s_addr, t_addr, page_sz,
 dt_sz_or_ver, os_ver) = struct.unpack("<10I", data[8:48])
cmdline = data[64:576].split(b"\x00", 1)[0].decode("ascii", "replace")
extra_cmd = data[608:1632].split(b"\x00", 1)[0].decode("ascii", "replace")
full_cmd = (cmdline + (" " + extra_cmd if extra_cmd else "")).strip()

def align(n, p):
    return ((n + p - 1) // p) * p if n > 0 else 0

k_off_file = page_sz
r_off_file = k_off_file + align(k_sz, page_sz)
s_off_file = r_off_file + align(r_sz, page_sz)

# Detect appended FDT inside the kernel payload (common on Qualcomm 3.10 kernels)
k_blob = data[k_off_file:k_off_file + k_sz]
fdt_idx = k_blob.find(b"\xd0\x0d\xfe\xed")
if fdt_idx != -1:
    k_only_sz = fdt_idx
    k_dtb_sz = k_sz - fdt_idx
    k_dtb_file_off = k_off_file + fdt_idx
else:
    k_only_sz = k_sz
    k_dtb_sz = 0
    k_dtb_file_off = 0

base = k_addr - 0x8000
# Header version 1/2 uses field 8 as header_version (<= 4); legacy QCDT uses dt_size
if dt_sz_or_ver <= 4:
    hdr_ver = dt_sz_or_ver
    hdr_dt_sz = 0
else:
    hdr_ver = 0
    hdr_dt_sz = dt_sz_or_ver
dt_off_file = s_off_file + align(s_sz, page_sz) if hdr_dt_sz > 0 else 0

os_patch = os_ver & 0x7ff
os_v = os_ver >> 11
os_str = f"{(os_v>>14)&0x7f}.{(os_v>>7)&0x7f}.{os_v&0x7f} ({2000+(os_patch>>4):04d}-{os_patch&0xf:02d})" if os_ver else "none"
sha = hashlib.sha256(data).hexdigest()

print(f"=== {label}: {path} ===")
print(f"  total_size : {len(data)} bytes (0x{len(data):x})")
print(f"  sha256     : {sha}")
print(f"  header_ver : {hdr_ver} | pagesize: {page_sz} | base: 0x{base:08x} | os_version: {os_str}")
print(f"  kernel     : size={k_sz} (gzip={k_only_sz}, appended_dtb={k_dtb_sz}) | mem_off=0x{k_addr-base:08x} | file_off=0x{k_off_file:x}")
print(f"  ramdisk    : size={r_sz} | mem_off=0x{r_addr-base:08x} | file_off=0x{r_off_file:x}")
print(f"  second     : size={s_sz} | mem_off=0x{s_addr-base:08x} | file_off=0x{s_off_file:x}")
if k_dtb_sz > 0:
    print(f"  dt (append): size={k_dtb_sz} | file_off=0x{k_dtb_file_off:x}")
elif hdr_dt_sz > 0:
    print(f"  dt (qcdt)  : size={hdr_dt_sz} | file_off=0x{dt_off_file:x}")
else:
    print(f"  dt         : size=0")
print(f"  tags_off   : 0x{t_addr-base:08x}")
print(f"  cmdline    : {full_cmd}")
PY
}

repack_boot() {
  local stock_img new_kernel out_img
  stock_img="$(abs_path "$1")"
  new_kernel="$(abs_path "$2")"
  out_img="$(abs_path "$3")"

  [[ -f "$stock_img" ]] || die "STOCK_BOOT_IMG not found: $stock_img"
  [[ -f "$new_kernel" ]] || die "NEW_KERNEL not found: $new_kernel"
  [[ -s "$new_kernel" ]] || die "NEW_KERNEL is empty: $new_kernel"

  local workdir tmp_out
  workdir="$(mktemp -d /tmp/repack_kenzo.XXXXXX)"
  tmp_out="$workdir/repacked.img"
  _REPACK_TMP_DIRS+=("$workdir")

  print_boot_info "BEFORE (stock)" "$stock_img"

  (
    cd "$workdir"
    "$MAGISKBOOT" unpack -n -h "$stock_img"
  ) || die "magiskboot unpack failed on $stock_img"

  [[ -f "$workdir/kernel" ]] || die "unpacked image has no kernel component"

  local stock_has_appended_dtb=0
  if [[ -f "$workdir/kernel_dtb" ]]; then
    stock_has_appended_dtb=1
  fi

  local new_has_fdt=0
  if has_fdt_magic "$new_kernel"; then
    new_has_fdt=1
  fi

  if [[ "$stock_has_appended_dtb" -eq 1 ]]; then
    if [[ "$new_has_fdt" -eq 1 ]]; then
      echo "INFO: Stock boot has appended DTB (kernel_dtb=$(wc -c < "$workdir/kernel_dtb") B); NEW_KERNEL also contains FDT magic (0xd00dfeed). Splitting NEW_KERNEL with magiskboot split -n."
      (
        cd "$workdir"
        rm -f kernel kernel_dtb
        "$MAGISKBOOT" split -n "$new_kernel"
      ) || die "magiskboot split failed on $new_kernel"
    else
      echo "INFO: Stock boot has appended DTB (kernel_dtb=$(wc -c < "$workdir/kernel_dtb") B); replacing kernel only with $new_kernel and keeping stock kernel_dtb."
      cp "$new_kernel" "$workdir/kernel"
    fi
  else
    if [[ "$new_has_fdt" -eq 1 ]]; then
      die "Stock boot has NO appended DTB, but NEW_KERNEL ($new_kernel) has an appended DTB (FDT magic 0xd00dfeed). Pass a kernel-only Image.gz instead."
    fi
    echo "INFO: Stock boot has NO appended DTB; keeping stock DT section (if any) and replacing kernel with $new_kernel."
    cp "$new_kernel" "$workdir/kernel"
  fi

  (
    cd "$workdir"
    "$MAGISKBOOT" repack -n "$stock_img" "$tmp_out"
  ) || die "magiskboot repack failed"

  [[ -f "$tmp_out" ]] || die "magiskboot did not produce output image"

  local out_size
  out_size="$(wc -c < "$tmp_out")"
  if [[ "$out_size" -gt "$BOOT_PARTITION_SIZE" ]]; then
    die "Repacked boot image ($out_size bytes) exceeds kenzo boot partition size ($BOOT_PARTITION_SIZE bytes / 64 MiB verified). Refusing to write $out_img."
  fi

  mkdir -p "$(dirname "$out_img")"
  cp "$tmp_out" "$out_img"
  rm -rf "$workdir"

  print_boot_info "AFTER (repacked)" "$out_img"
  echo "INFO: Output size $out_size / $BOOT_PARTITION_SIZE bytes (verified BoardConfig BOARD_BOOTIMAGE_PARTITION_SIZE) -> OK: $out_img"
}

run_selftest() {
  local stock_dtb_kern="$HERE/out/kenzo/stock/Image.gz-dtb"
  local stock_kern="$HERE/out/kenzo/stock/Image.gz"
  local patched_kern="$HERE/out/kenzo/patched/Image.gz"

  [[ -f "$stock_dtb_kern" ]] || die "Missing $stock_dtb_kern"
  [[ -f "$stock_kern" ]] || die "Missing $stock_kern"
  [[ -f "$patched_kern" ]] || die "Missing $patched_kern"

  local stdir
  stdir="$(mktemp -d /tmp/repack_kenzo_selftest.XXXXXX)"
  _REPACK_TMP_DIRS+=("$stdir")

  # 1. Build a tiny cpio.gz ramdisk and synthetic stock-like boot image from stock/Image.gz-dtb
  mkdir -p "$stdir/rd"
  printf '#!/bin/sh\necho selftest\n' > "$stdir/rd/init"
  chmod +x "$stdir/rd/init"
  (cd "$stdir/rd" && echo "init" | cpio -o -H newc --quiet | gzip -9 > "$stdir/ramdisk.cpio.gz")

  python3 - "$stock_dtb_kern" "$stdir/ramdisk.cpio.gz" "$stdir/synth_stock.img" <<'PY'
import hashlib, struct, sys

k_path, r_path, out_path = sys.argv[1], sys.argv[2], sys.argv[3]
with open(k_path, "rb") as f:
    kernel = f.read()
with open(r_path, "rb") as f:
    ramdisk = f.read()

pagesize = 2048
base = 0x80000000
k_addr = base + 0x8000
r_addr = base + 0x01000000
s_addr = base + 0x00F00000
t_addr = base + 0x100
cmdline = b"console=ttyHSL0,115200,n8 androidboot.hardware=qcom selftest=1"

h = hashlib.sha1()
h.update(kernel); h.update(struct.pack("<I", len(kernel)))
h.update(ramdisk); h.update(struct.pack("<I", len(ramdisk)))
h.update(b""); h.update(struct.pack("<I", 0))
h.update(struct.pack("<4I", t_addr, pagesize, 0, 0))
img_id = h.digest() + b"\x00" * 12

hdr = struct.pack(
    "<8s10I16s512s32s1024s",
    b"ANDROID!",
    len(kernel), k_addr,
    len(ramdisk), r_addr,
    0, s_addr,
    t_addr, pagesize,
    0, 0,
    b"",
    cmdline[:512],
    img_id,
    b""
)
hdr_pad = hdr + b"\x00" * (pagesize - len(hdr))
def pad(b):
    rem = len(b) % pagesize
    return b + (b"\x00" * (pagesize - rem) if rem else b"")

with open(out_path, "wb") as f:
    f.write(hdr_pad)
    f.write(pad(kernel))
    f.write(pad(ramdisk))
PY

  # Record stock kernel_dtb and ramdisk hashes
  mkdir -p "$stdir/u_stock"
  (cd "$stdir/u_stock" && "$MAGISKBOOT" unpack -n -h "$stdir/synth_stock.img" >/dev/null)
  local expected_stock_k_sha expected_stock_dtb_sha expected_rd_sha expected_patched_k_sha
  expected_stock_k_sha="$(sha256sum "$stock_kern" | awk '{print $1}')"
  expected_stock_dtb_sha="$(sha256sum "$stdir/u_stock/kernel_dtb" | awk '{print $1}')"
  expected_rd_sha="$(sha256sum "$stdir/u_stock/ramdisk.cpio" | awk '{print $1}')"
  expected_patched_k_sha="$(sha256sum "$patched_kern" | awk '{print $1}')"

  # 2. Round-trip with stock/Image.gz
  "$0" "$stdir/synth_stock.img" "$stock_kern" "$stdir/out_roundtrip.img"
  mkdir -p "$stdir/u_rt"
  (cd "$stdir/u_rt" && "$MAGISKBOOT" unpack -n -h "$stdir/out_roundtrip.img" >/dev/null)
  [[ "$(sha256sum "$stdir/u_rt/kernel" | awk '{print $1}')" == "$expected_stock_k_sha" ]] || die "Round-trip kernel sha256 mismatch"
  [[ "$(sha256sum "$stdir/u_rt/kernel_dtb" | awk '{print $1}')" == "$expected_stock_dtb_sha" ]] || die "Round-trip kernel_dtb sha256 mismatch"
  [[ "$(sha256sum "$stdir/u_rt/ramdisk.cpio" | awk '{print $1}')" == "$expected_rd_sha" ]] || die "Round-trip ramdisk sha256 mismatch"
  cmp -s "$stdir/u_stock/header" "$stdir/u_rt/header" || die "Round-trip header mismatch"

  # 3. Round-trip with stock/Image.gz-dtb
  "$0" "$stdir/synth_stock.img" "$stock_dtb_kern" "$stdir/out_roundtrip_dtb.img"
  mkdir -p "$stdir/u_rt_dtb"
  (cd "$stdir/u_rt_dtb" && "$MAGISKBOOT" unpack -n -h "$stdir/out_roundtrip_dtb.img" >/dev/null)
  [[ "$(sha256sum "$stdir/u_rt_dtb/kernel" | awk '{print $1}')" == "$expected_stock_k_sha" ]] || die "Round-trip dtb kernel sha256 mismatch"
  [[ "$(sha256sum "$stdir/u_rt_dtb/kernel_dtb" | awk '{print $1}')" == "$expected_stock_dtb_sha" ]] || die "Round-trip dtb kernel_dtb sha256 mismatch"

  # 4. Patched kernel with patched/Image.gz (must preserve stock kernel_dtb and ramdisk)
  "$0" "$stdir/synth_stock.img" "$patched_kern" "$stdir/out_patched.img"
  mkdir -p "$stdir/u_pat"
  (cd "$stdir/u_pat" && "$MAGISKBOOT" unpack -n -h "$stdir/out_patched.img" >/dev/null)
  [[ "$(sha256sum "$stdir/u_pat/kernel" | awk '{print $1}')" == "$expected_patched_k_sha" ]] || die "Patched kernel sha256 mismatch"
  [[ "$(sha256sum "$stdir/u_pat/kernel_dtb" | awk '{print $1}')" == "$expected_stock_dtb_sha" ]] || die "Patched kernel_dtb sha256 mismatch"
  [[ "$(sha256sum "$stdir/u_pat/ramdisk.cpio" | awk '{print $1}')" == "$expected_rd_sha" ]] || die "Patched ramdisk sha256 mismatch"
  cmp -s "$stdir/u_stock/header" "$stdir/u_pat/header" || die "Patched header mismatch"

  echo "SELFTEST OK"
}

_REPACK_TMP_DIRS=()
cleanup_all_tmps() {
  local d
  for d in "${_REPACK_TMP_DIRS[@]:-}"; do
    [[ -n "$d" ]] && rm -rf "$d"
  done
}
trap cleanup_all_tmps EXIT

main() {
  require_tools
  if [[ $# -eq 1 ]]; then
    case "$1" in
      -h|--help)
        usage
        exit 0
        ;;
      --selftest)
        run_selftest
        exit 0
        ;;
      *)
        usage >&2
        exit 1
        ;;
    esac
  fi

  if [[ $# -ne 3 ]]; then
    usage >&2
    exit 1
  fi

  repack_boot "$1" "$2" "$3"
}

main "$@"
