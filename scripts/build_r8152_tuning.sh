#!/bin/bash
# Build the r8152_rtk tuning variants (t1, t2, t3) for the 4.4.261-perf+ phone kernel.
# Run inside WSL Ubuntu-22.04 (paths below are WSL paths):
#   wsl -d Ubuntu-22.04 -u root -- bash -lc "/mnt/e/android-usb-ethernet/scripts/build_r8152_tuning.sh"
# Steps: (1) rebuild the patched baseline from pristine source + driver/r8152_rtk.patch,
# (2) check each variant dir out/tune/tN differs from baseline only in r8152.c and
# keeps MODULENAME "r8152_rtk", (3) write driver/tuning/tN.patch (diff vs baseline),
# (4) build each variant with the same make flags as build_r8152_module.sh,
# (5) verify vermagic, alias, name, undefined symbols; copy to out/r8152_rtk_tN.ko.
set -eo pipefail
REPO=/mnt/e/android-usb-ethernet
KERNEL_DIR=$HOME/k/kernel
OUT_DIR=$HOME/k/kernel/out
TOOLCHAIN=$HOME/k
SRC_DIR=$HOME/k/r8152
TUNE=$REPO/out/tune
DEST=$REPO/out
VARIANTS="${VARIANTS:-t1 t2 t3}"
export PATH="$TOOLCHAIN/clang/bin:$TOOLCHAIN/gcc64/bin:$TOOLCHAIN/gcc32/bin:$PATH"
VERMAGIC='4.4.261-perf+ SMP preempt mod_unload modversions aarch64'

# (1) baseline
BASE_W=$HOME/k/r8152_tune_base
rm -rf "$BASE_W"; mkdir -p "$BASE_W"
(cd "$SRC_DIR" && tar --exclude=.git -cf - .) | (cd "$BASE_W" && tar -xf -)
cd "$BASE_W" && patch -p1 --quiet < "$REPO/driver/r8152_rtk.patch"
rm -rf "$TUNE/base"; mkdir -p "$TUNE/base"; cp -r "$BASE_W"/. "$TUNE/base/"
rm -rf "$TUNE/base/.git"

# (2)+(3) scope check and patches
mkdir -p "$REPO/driver/tuning"
for v in $VARIANTS; do
  test -d "$TUNE/$v" || { echo "ERROR: missing $TUNE/$v" >&2; exit 1; }
  for f in $(cd "$TUNE/base" && ls *.c *.h Makefile 2>/dev/null); do
    if ! cmp -s "$TUNE/base/$f" "$TUNE/$v/$f"; then
      [ "$f" = "r8152.c" ] || { echo "ERROR: $v touched out-of-scope file $f" >&2; exit 1; }
    fi
  done
  grep -q '#define MODULENAME[[:space:]]*"r8152_rtk"' "$TUNE/$v/r8152.c" || { echo "ERROR: $v MODULENAME changed" >&2; exit 1; }
  if grep -q $'\r' "$TUNE/$v/r8152.c"; then echo "ERROR: $v has CRLF" >&2; exit 1; fi
  diff -u --label a/r8152.c --label b/r8152.c "$TUNE/base/r8152.c" "$TUNE/$v/r8152.c" > "$REPO/driver/tuning/$v.patch" || true
  test -s "$REPO/driver/tuning/$v.patch" || { echo "ERROR: $v has no changes" >&2; exit 1; }
  echo "$v: $(grep -c '^+[^+]' "$REPO/driver/tuning/$v.patch") added, $(grep -c '^-[^-]' "$REPO/driver/tuning/$v.patch") removed lines"
done

# (4)+(5) build each variant
for v in $VARIANTS; do
  W=$HOME/k/r8152_tune_$v
  rm -rf "$W"; mkdir -p "$W"
  (cd "$TUNE/$v" && tar -cf - .) | (cd "$W" && tar -xf -)
  cd "$W"
  MAKEFILES="$REPO/scripts/extmod_prepare0.mk" make -C "$KERNEL_DIR" O="$(readlink -f "$OUT_DIR")" M="$W" \
    ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
    CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- \
    modules > "$W/build.log" 2>&1 || { tail -n 40 "$W/build.log" >&2; echo "ERROR: build failed for $v" >&2; exit 1; }
  if grep -q 'undefined!' "$W/build.log"; then echo "ERROR: undefined symbols in $v" >&2; exit 1; fi
  KO="$W/r8152_rtk.ko"
  vm=$(modinfo -F vermagic "$KO"); [ "$vm" = "$VERMAGIC" ] || { echo "ERROR: vermagic '$vm' ($v)" >&2; exit 1; }
  modinfo -F alias "$KO" | grep -q '^usb:v0BDAp8153' || { echo "ERROR: alias missing ($v)" >&2; exit 1; }
  nm=$(modinfo -F name "$KO"); [ "$nm" = "r8152_rtk" ] || { echo "ERROR: module name '$nm' ($v)" >&2; exit 1; }
  mkdir -p "$DEST"
  cp "$KO" "$DEST/r8152_rtk_$v.ko"
  echo "OK: $v -> $DEST/r8152_rtk_$v.ko warnings=$(grep -ci 'warning:' "$W/build.log")"
done
echo "ALL OK: $VARIANTS"
