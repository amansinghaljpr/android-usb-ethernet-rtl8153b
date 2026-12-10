# Porting to another phone

Purpose: step-by-step instructions to build `r8152_rtk.ko` (module route) or rebuild a kernel (no-module route) for another Android phone.

Goal: build `r8152_rtk.ko` that loads on your phone's kernel. Expect a few hours, mostly the one-time kernel build.

## Prerequisites

- Root (Magisk or similar).
- `CONFIG_MODULES=y` and no forced signatures. Check on the phone: `zcat /proc/config.gz | grep -E 'CONFIG_MODULES=|MODULE_SIG_FORCE|MODVERSIONS|MODULE_SIG='`. If `CONFIG_MODULES` is not set or `CONFIG_MODULE_SIG_FORCE=y`, see "If this does not work".
- The kernel source for your exact build. Find it from `uname -a`, `getprop ro.build.fingerprint` and the ROM's device tree (for LineageOS, `lineage.dependencies` names the kernel repo and branch). For stock firmware use the OEM's GPL source release. The source must match the running kernel, not just the version number.
- The toolchain named in `cat /proc/version` (compiler and version). Old kernels often use only gcc 4.9; then use gcc instead of clang.
- A Linux build machine (WSL2 Ubuntu 22.04 works). Build on a Linux filesystem, not on a mounted Windows drive. About 10 GB free. Packages: `git bc bison flex libssl-dev make libc6-dev libncurses-dev python3 cpio kmod curl xz-utils zip`.
- Realtek's driver, v2.22.1, from Realtek's site or a mirror such as https://github.com/wget/realtek-r8152-linux. Use a clean git checkout (the build script runs `git checkout -- .` and then applies the patch).

## Steps

1. **Get the phone's config.** Use `zcat`, not `cat`:
   `adb exec-out "su -c 'zcat /proc/config.gz'" > phone.config`
   (`configs/x01bd_phone.config` is the one used for the X01BD, for reference.)
2. **Get the kernel source and toolchain** into some directory, for example `~/k/kernel`, `~/k/clang`, `~/k/gcc64`, `~/k/gcc32`, `~/k/r8152`.
3. **Build the whole kernel once** to get `Module.symvers` and matching headers:
   ```
   cp phone.config ~/k/kernel/out/.config
   make -C ~/k/kernel O=out ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
        CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- olddefconfig
   make -C ~/k/kernel O=out <same variables> -j$(nproc)
   ```
   Adjust variables for your architecture and compiler. If the build fails with "multiple definition of yylloc", add `HOSTCFLAGS=-fcommon`. Check `out/include/config/kernel.release` equals `uname -r` of the phone, and `out/Module.symvers` exists.
4. **Build the module:**
   ```
   KERNEL_DIR=~/k/kernel OUT_DIR=~/k/kernel/out TOOLCHAIN=~/k SRC_DIR=~/k/r8152 \
     scripts/build_r8152_module.sh
   ```
   Variables (positional arguments 1-3 also work: KERNEL_DIR, OUT_DIR, TOOLCHAIN):
   - `KERNEL_DIR`: kernel source (default `~/k/kernel`)
   - `OUT_DIR`: the `O=` build directory (default `$KERNEL_DIR/out`)
   - `TOOLCHAIN`: directory holding `clang/bin`, `gcc64/bin`, `gcc32/bin`; or set `CLANG_BIN`, `GCC64_BIN`, `GCC32_BIN` directly
   - `SRC_DIR`: clean Realtek r8152 v2.22.1 checkout (default `~/k/r8152`)
   - `WORK_DIR`: scratch copy (default `~/k/r8152_rtk_build`)
   - `DEST`: output directory (default `out/` in this repo)

   The script is written for arm64 with clang. For another arch or compiler, edit the `make` line. The script stops if modpost reports `undefined!` symbols.
5. **Check vermagic.** The script prints it. It must equal the phone's kernel string exactly:
   ```
   modinfo out/r8152_rtk.ko | grep vermagic
   adb shell uname -r         # compare
   ```
   Also compare flags (SMP, preempt, mod_unload, modversions) with the phone's built-in modules or the output of `dmesg` on a failed load.
6. **Test by hand**, dongle unplugged, with someone near the phone:
   ```
   adb push out/r8152_rtk.ko /data/local/tmp/
   adb shell su -c 'insmod /data/local/tmp/r8152_rtk.ko'
   ```
   Then plug in the dongle and check `ip addr show eth0` and `dmesg | grep r8152`.
7. **Make it permanent** with the Magisk module in `magisk/r8152_rtk/`: copy your `.ko` into it, zip it, install it in Magisk.

## If this does not work (no module support / CRC mismatch)

If `CONFIG_MODULES` is not set, `CONFIG_MODULE_SIG_FORCE=y` is enabled, or `Module.symvers` CRCs will not match because vendor patches are missing, a `.ko` module cannot load. Use the **kernel rebuild route** instead (demonstrated on the Xiaomi Redmi Note 3 in [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md) and [QUICKSTART_KERNEL_FLASH.md](QUICKSTART_KERNEL_FLASH.md)):

1. **Back up stock `boot.img` first** (for unrooted phones with an unlocked bootloader, RAM-boot TWRP via `fastboot boot`, `dd` `/dev/block/bootdevice/by-name/boot`, pull to PC, and verify `sha256sum`). Never wipe `userdata`.
2. **Replace the in-tree Realtek driver** in the kernel tree: copy `r8152.c` and `compatibility.h` (Realtek v2.22.1) into `drivers/net/usb/`. No driver rename (`r8152_rtk`) is needed when built in.
3. **Add kernel-version shims if on 3.10–4.6:** for 3.10, apply `driver/kenzo/apply_3_10_shims.py` (`netif_trans_update`, `in_compat_syscall`, `dev_consume_skb_any`, `skb_queue_len_lockless`, `strscpy`, and `#ifdef CONFIG_ACPI` stub for MAC passthrough) and merge a USB-net config fragment like `driver/kenzo/kenzo_usbnet.config` (`CONFIG_USB_USBNET=y`, `CONFIG_USB_RTL8152=y`, etc.). See `driver/kenzo/build_kenzo_usb.sh`.
4. **Repack with the phone's own DTB, ramdisk, and cmdline:** pass kernel-only `Image.gz` (not the kernel tree's `Image.gz-dtb`) to `magiskboot` (see `scripts/repack_kenzo_boot.sh` for the Redmi Note 3 example and partition-size check).
5. **Dry-run with `fastboot boot` first** so a bad kernel recovers on reboot. Flash (`fastboot flash boot`) only after RAM-boot and dongle verification succeed.

- **CDC-ECM alternative:** The dongle has a second USB configuration (CDC-ECM) that the built-in `cdc_ether` driver could run, with no build at all. `scripts/ecm_bind.sh` is an untested attempt: it adds a dynamic ID to `cdc_ether`, switches the dongle to configuration 2 and binds it by hand. Needs a kernel with `cdc_ether` and dynamic IDs with a reference device. Use it as a starting point only.

## Troubleshooting

| Symptom | Likely cause and fix |
|---------|----------------------|
| `insmod: Exec format error` | vermagic mismatch (kernel release string or flags). Rebuild with the exact source and config. `dmesg` shows `version magic ... should be ...`. |
| `disagrees about version of symbol X` | MODVERSIONS CRC mismatch. Wrong source commit, config differs, or `Module.symvers` is from another build. Redo step 3 with the phone's own config. |
| `Unknown symbol X in module` | The kernel lacks something the driver needs (config option off), or a compat shim is missing. Look at `dmesg`. |
| `insmod` ok, no `eth0` | Replug the dongle. Check `dmesg | grep r8152` and `lsusb`/`/sys/bus/usb/devices`. If the module registered but never probed, the ID may differ from `0bda:8153`; check the ID table in `r8152.c`. |
| `File exists` / `-EBUSY` on load | The driver name is still `r8152`. The patch was not applied. |
| `eth0` exists but no IP | Android EthernetService not running (`dumpsys ethernet`), or the router gives no DHCP lease. Test `ip link`, `ip addr`, `logcat | grep -i ethernet`. |
| `eth0` up, no internet | Check default route (`ip route`) and that Wi-Fi vs Ethernet priority is sane. |
| Permission denied | You need a root shell and an SELinux domain that allows `insmod` (Magisk su normally does). |
| Phone reboots on load | Kernel panic from a mismatched build. Do not retry; recheck steps 3-5. |
