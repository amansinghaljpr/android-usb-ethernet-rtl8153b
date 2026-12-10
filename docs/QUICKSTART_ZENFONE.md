# Quick start: module route (ZenFone Max Pro M2 / CONFIG_MODULES=y)

Purpose: exact commands to build, load, and persist `r8152_rtk.ko` on a rooted phone with module support.

> **Note:** A `.ko` only loads on the **exact kernel version and config** it was built for. These steps match the ASUS ZenFone Max Pro M2 (`ASUS_X01BD`, LineageOS 18.1, kernel `4.4.261-perf+`). For another phone or kernel, see [PORTING.md](PORTING.md).

## Before you start

- Phone: rooted with Magisk, USB host support (`android.hardware.usb.host`), `CONFIG_MODULES=y`, `CONFIG_MODULE_SIG` not set.
- Build host: Linux or WSL2 Ubuntu 22.04 on a Linux filesystem (for example `~/k/`), ~10 GB free.
- Packages on build host: `build-essential bc bison flex libssl-dev libelf-dev git curl python3 cpio kmod lz4 xz-utils zlib1g-dev`.
- Windows Git Bash users: prefix `adb` commands that pass `/data/...` paths with `MSYS_NO_PATHCONV=1`, or MSYS rewrites the path.

## Step 1: Check your phone and dongle

Run with the RTL8153B dongle plugged in (use wireless adb via `adb tcpip 5555` if the dongle occupies the single USB port):

```bash
adb shell "su -c 'dmesg | grep -E \"0bda|r8152\" | tail -n 10'"
adb shell "su -c 'zcat /proc/config.gz' | grep -E 'CONFIG_MODULES=|CONFIG_MODVERSIONS=|CONFIG_MODULE_SIG='"
adb shell "uname -r"
adb shell "pm list features | grep usb.host"
```

Expected output:

```text
usb 1-1: New USB device found, idVendor=0bda, idProduct=8153
r8152 1-1:1.0 (unnamed net_device) (uninitialized): Unknown version 0x6010
CONFIG_MODULES=y
CONFIG_MODVERSIONS=y
# CONFIG_MODULE_SIG is not set
4.4.261-perf+
feature:android.hardware.usb.host
```

If `CONFIG_MODULES` is not `y`, use [QUICKSTART_KERNEL_FLASH.md](QUICKSTART_KERNEL_FLASH.md) instead.

Rollback: read-only checks; nothing changed on the phone.

## Step 2: Pull the phone's kernel config

Always use `zcat` inside `adb exec-out`; plain `cat /proc/config.gz` produces a corrupted file.

```bash
adb exec-out "su -c 'zcat /proc/config.gz'" > configs/phone.config
wc -l configs/phone.config
```

Expected output (for ZenFone X01BD):

```text
5022 configs/phone.config
```

Rollback: `rm -f configs/phone.config` (for X01BD, `configs/x01bd_phone.config` is already in this repo).

## Step 3: Prepare the kernel tree and build `Module.symvers`

On the build host (Ubuntu 22.04 WSL), clone the matching kernel source (`LineageOS/android_kernel_asus_sdm660` branch `lineage-18.1` for X01BD), toolchains (AOSP `clang` + `gcc64` + `gcc32`), and Realtek `r8152` v2.22.1 into `~/k/` (see [ENVIRONMENT.md](ENVIRONMENT.md) and [PORTING.md](PORTING.md) for exact commits). On Ubuntu 22.04, link `python` to `python3` for AOSP wrapper scripts:

```bash
sudo ln -sf /usr/bin/python3 /usr/bin/python
mkdir -p ~/k/kernel/out
cp configs/x01bd_phone.config ~/k/kernel/out/.config
export PATH="$HOME/k/clang/bin:$HOME/k/gcc64/bin:$HOME/k/gcc32/bin:$PATH"
make -C ~/k/kernel O=~/k/kernel/out ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- olddefconfig
make -C ~/k/kernel O=~/k/kernel/out ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- \
  CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- -j"$(nproc)"
cat ~/k/kernel/out/include/config/kernel.release
ls -l ~/k/kernel/out/Module.symvers
```

Expected output:

```text
4.4.261-perf+
-rw-r--r-- ... 555665 ... /.../k/kernel/out/Module.symvers
```

`kernel.release` must match `adb shell uname -r` character for character.

Rollback: `rm -rf ~/k/kernel/out` (host only).

## Step 4: Build `r8152_rtk.ko`

From the repo root on the build host:

```bash
KERNEL_DIR=~/k/kernel OUT_DIR=~/k/kernel/out TOOLCHAIN=~/k SRC_DIR=~/k/r8152 \
  scripts/build_r8152_module.sh
```

Expected output:

```text
vermagic:       4.4.261-perf+ SMP preempt mod_unload modversions aarch64
depends:        
alias:          usb:v0BDAp8153d*dc*dsc*dp*icFFisc*ip*in*
OK: .../out/r8152_rtk.ko
```

The script exits with an error if `modpost` reports any `undefined!` symbol.

Rollback: `rm -f out/r8152_rtk.ko` (host only).

## Step 5: Test-load the module manually

Unplug the dongle first, push the module, load it, then plug the dongle in:

```bash
MSYS_NO_PATHCONV=1 adb push out/r8152_rtk.ko /data/local/tmp/
adb shell "su -c 'insmod /data/local/tmp/r8152_rtk.ko'"
```

Expected output after plugging in the dongle (`adb shell "su -c 'dmesg | grep r8152_rtk | tail -n 5'"` and `adb shell ip addr show eth0`):

```text
r8152_rtk: loading out-of-tree module taints kernel.
r8152_rtk 1-1:1.0 eth0: v2.22.1 (2026/06/03)
usbcore: registered new interface driver r8152_rtk
r8152_rtk 1-1:1.0 eth0: carrier on
    inet 192.168.1.xxx/24 ... eth0
```

Verify connectivity: `adb shell "ping -I eth0 -c 3 8.8.8.8"` should show `0% packet loss`. Do **not** force-load with `insmod -f` if you get `Exec format error` or `disagrees about version`.

Rollback: `adb shell "su -c 'rmmod r8152_rtk'"` or simply reboot the phone (nothing is permanent yet).

## Step 6: Install the Magisk module for boot persistence

Push the Magisk module files and your built `.ko` to `/data/adb/modules/r8152_rtk/` (or zip `magisk/r8152_rtk/` with `r8152_rtk.ko` inside and install via the Magisk app):

```bash
MSYS_NO_PATHCONV=1 adb push magisk/r8152_rtk/module.prop /data/local/tmp/
MSYS_NO_PATHCONV=1 adb push magisk/r8152_rtk/service.sh /data/local/tmp/
adb shell "su -c 'mkdir -p /data/adb/modules/r8152_rtk && \
  cp /data/local/tmp/module.prop /data/local/tmp/service.sh /data/local/tmp/r8152_rtk.ko /data/adb/modules/r8152_rtk/ && \
  chmod 644 /data/adb/modules/r8152_rtk/module.prop /data/adb/modules/r8152_rtk/r8152_rtk.ko && \
  chmod 755 /data/adb/modules/r8152_rtk/service.sh && \
  chown -R root:root /data/adb/modules/r8152_rtk && \
  chcon -R u:object_r:system_file:s0 /data/adb/modules/r8152_rtk'"
adb reboot
```

After reboot, verify:

```bash
adb shell "cat /data/local/tmp/r8152_rtk.log"
adb shell "grep r8152_rtk /proc/modules"
adb shell "ip addr show eth0"
```

Expected output:

```text
... insmod rc=0
r8152_rtk 300644 0 - Live 0x...
    inet 192.168.1.xxx/24 ... eth0
```

Rollback:

- Disable without removing: `adb shell "su -c 'touch /data/adb/modules/r8152_rtk/disable'"` and reboot.
- Remove completely: `adb shell "su -c 'rm -rf /data/adb/modules/r8152_rtk'"` and reboot.
- If the phone fails to boot cleanly: boot TWRP (or use adb if it is up) and create `/data/adb/modules/r8152_rtk/disable`, then reboot. This disables the module without touching anything else.

## Building for another phone

This guide is verified for the ASUS ZenFone Max Pro M2 (`X01BD`, kernel `4.4.261-perf+`). To adapt it to another phone with `CONFIG_MODULES=y`, follow [PORTING.md](PORTING.md).
