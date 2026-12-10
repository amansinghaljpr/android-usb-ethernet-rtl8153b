#!/bin/bash
# Build the kenzo (Redmi Note 3, kernel 3.10.108-Escrima-X28) Image.gz-dtb, stock or with built-in USB networking.
# Run inside WSL Ubuntu-22.04 as root. PATCHED=0 gives the stock build; PATCHED=1 adds r8152 v2.22.1 + USB net.
# Needs: $REALTEK = clean Realtek v2.22.1 checkout (git 328eb09), $HERE/out/kenzo/kenzo_phone.config (phone /proc/config.gz).
set -eo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
WORK="${WORK:-$HOME/k/kenzo-src}"
PATCHED="${PATCHED:-1}"
REALTEK="${REALTEK:-$HOME/k/r8152}"
PHONE_CONFIG="$HERE/out/kenzo/kenzo_phone.config"
SRC_URL="https://codeload.github.com/AmolAmrit/Escrima_kernel_xiaomi_msm8956/tar.gz/refs/heads/pie-jackfix"
export PATH="$HOME/k/gcc64/bin:$HOME/k/gcc32/bin:$PATH"
MK=(make O=out ARCH=arm64 CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- HOSTCFLAGS=-fcommon)

mkdir -p "$WORK" && cd "$WORK"
[ -f pie-jackfix.tgz ] || curl -fL -o pie-jackfix.tgz "$SRC_URL"
rm -rf kenzo-usb && mkdir kenzo-usb && tar xzf pie-jackfix.tgz -C kenzo-usb --strip-components=1
cd kenzo-usb
# Build-env fixes: the 2019-2020 Escrima tree has a py2-only gcc wrapper and a gcc-10+ host dtc issue
sed -i 's|^CC\t\t= \$(srctree)/scripts/gcc-wrapper.py \$(REAL_CC)|CC\t\t= $(REAL_CC)|' Makefile
mkdir -p out && cp "$PHONE_CONFIG" out/.config
if [ "$PATCHED" = "1" ]; then
  cp "$REALTEK/r8152.c" "$REALTEK/compatibility.h" drivers/net/usb/
  python3 "$HERE/driver/kenzo/apply_3_10_shims.py" drivers/net/usb
  FRAG="$(mktemp)"; grep -v '^#' "$HERE/driver/kenzo/kenzo_usbnet.config" | grep -v '^$' > "$FRAG"
  for k in CONFIG_MODULES CONFIG_MODVERSIONS CONFIG_MODULE_SIG CONFIG_USB_USBNET CONFIG_USB_NET_CDCETHER \
           CONFIG_USB_NET_CDC_NCM CONFIG_USB_NET_AX8817X CONFIG_USB_NET_AX88179_178A CONFIG_USB_RTL8152; do
    sed -i -e "/^$k=/d" -e "/^# $k is not set/d" out/.config
  done
  cat "$FRAG" >> out/.config && rm -f "$FRAG"
fi
"${MK[@]}" olddefconfig
"${MK[@]}" -j"$(nproc)" Image.gz-dtb
ls -l out/arch/arm64/boot/Image.gz-dtb
