#!/bin/bash
# Build Realtek out-of-tree r8152 (v2.22.1) as renamed module r8152_rtk.ko
# for an already-built Android kernel tree.
# Usage: KERNEL_DIR=~/k/kernel OUT_DIR=~/k/kernel/out TOOLCHAIN=~/k [SRC_DIR=~/k/r8152] \
#          scripts/build_r8152_module.sh
# TOOLCHAIN dir must contain clang/bin gcc64/bin gcc32/bin (or set CLANG_BIN, GCC64_BIN, GCC32_BIN).
set -eo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL_DIR="${1:-${KERNEL_DIR:-$HOME/k/kernel}}"
OUT_DIR="${2:-${OUT_DIR:-$KERNEL_DIR/out}}"
TOOLCHAIN="${3:-${TOOLCHAIN:-$HOME/k}}"
SRC_DIR="${SRC_DIR:-$HOME/k/r8152}"          # pristine upstream git checkout (v2.22.1)
WORK_DIR="${WORK_DIR:-$HOME/k/r8152_rtk_build}"
DEST="${DEST:-$HERE/out}"
export PATH="${CLANG_BIN:-$TOOLCHAIN/clang/bin}:${GCC64_BIN:-$TOOLCHAIN/gcc64/bin}:${GCC32_BIN:-$TOOLCHAIN/gcc32/bin}:$PATH"

rm -rf "$WORK_DIR"
cp -r "$SRC_DIR" "$WORK_DIR"
cd "$WORK_DIR"
git checkout -q -- . 2>/dev/null || true
patch -p1 < "$HERE/driver/r8152_rtk.patch"

# O= must be absolute; kernel needs absolute paths for M=
# Android 4.4 arch/arm64 vdso_prepare needs prepare0, undefined for external modules
MAKEFILES="$HERE/scripts/extmod_prepare0.mk" make -C "$KERNEL_DIR" O="$(readlink -f "$OUT_DIR")" M="$WORK_DIR" \
  ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- \
  modules 2>&1 | tee "$WORK_DIR/build.log"
if grep -q 'undefined!' "$WORK_DIR/build.log"; then echo "ERROR: undefined symbols" >&2; exit 1; fi

mkdir -p "$DEST"
cp "$WORK_DIR/r8152_rtk.ko" "$DEST/"
modinfo "$DEST/r8152_rtk.ko" | grep -E '^(name|vermagic|depends|version)|v0BDAp8153'
echo "OK: $DEST/r8152_rtk.ko"
