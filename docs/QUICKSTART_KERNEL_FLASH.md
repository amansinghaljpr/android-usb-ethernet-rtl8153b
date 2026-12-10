# Quick start: kernel rebuild route (Redmi Note 3 / no module support)

Purpose: exact commands to rebuild a kernel with Realtek v2.22.1 built in, test-boot it from RAM, and flash it safely.

> **Note:** A rebuilt boot image only works on the **exact device, ROM, kernel version, and config** it was built for. These steps follow the Xiaomi Redmi Note 3 (`kenzo`, LineageOS 18.1, kernel `3.10.108-Escrima-X28-Kamui-LightningBlade-PurpleLightning`, unrooted, `CONFIG_MODULES` off). For another phone, see [PORTING.md](PORTING.md) and [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md).

## Safety rules

1. **Back up the stock boot image first** and verify its SHA-256 hash on your PC before flashing anything.
2. **Never wipe `userdata`**. Only touch the `boot` partition, and never flash before a `fastboot boot` RAM test passes.
3. **Always repack using the stock DTB, ramdisk, and cmdline** from your own phone's `boot.img` (use `Image.gz`, not the source tree's `Image.gz-dtb`).

## Step 1: Check phone state and bootloader unlock

```bash
adb shell "uname -a"
adb shell "zcat /proc/config.gz | grep -E 'CONFIG_MODULES=|CONFIG_USB_RTL8152=|CONFIG_USB_USBNET='"
adb reboot bootloader
fastboot oem device-info
```

Expected output:

```text
Linux localhost 3.10.108-Escrima-X28-Kamui-LightningBlade-PurpleLightning ...
# CONFIG_MODULES is not set
...
(bootloader) Device unlocked: true
```

If `Device unlocked: true` is missing, stop—you cannot `fastboot boot` or `fastboot flash`.

Rollback: `fastboot reboot` returns directly to Android.

## Step 2: Pull `/proc/config.gz` and back up stock `boot.img`

If your phone has no root (`uid=2000`), download official TWRP `3.7.0_9-0-kenzo` from `dl.twrp.me` (verify SHA-256 `530387c1...`) into `out/kenzo/recovery/`, and boot TWRP into RAM once (`fastboot boot`) to dump the `boot` partition without modifying flash storage:

```bash
mkdir -p out/kenzo
adb exec-out "zcat /proc/config.gz" > out/kenzo/kenzo_phone.config
adb reboot bootloader
fastboot boot out/kenzo/recovery/twrp-3.7.0_9-0-kenzo.img
```

Wait for TWRP to come up, then pull the stock `boot` partition (and optionally `recovery`):

```bash
adb shell "ls -l /dev/block/bootdevice/by-name/boot"
adb shell "dd if=/dev/block/bootdevice/by-name/boot of=/tmp/boot_stock.img"
adb pull /tmp/boot_stock.img out/kenzo/stock_boot.img
sha256sum out/kenzo/stock_boot.img
adb reboot
```

Expected output:

```text
lrwxrwxrwx ... /dev/block/bootdevice/by-name/boot -> /dev/block/mmcblk0p21
67108864 bytes ... copied ...
<64-hex-char sha256>  out/kenzo/stock_boot.img
```

(Verify the `sha256sum` on the phone in `/tmp/boot_stock.img` matches the pulled file on the PC.) Note: wireless adb on `kenzo` does not survive reboots; run `adb tcpip 5555` over USB after booting Android if needed.

Rollback: `adb reboot` (TWRP was only RAM-booted; flash storage is untouched).

## Step 3: Build the patched kernel (WSL Ubuntu 22.04)

Requires Realtek `r8152` v2.22.1 at `~/k/r8152` and LineageOS gcc 4.9 toolchains at `~/k/gcc64` and `~/k/gcc32` (if `aarch64-linux-android-gcc` is a Python wrapper, replace it with the `real-*` binary per [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md)), plus `out/kenzo/kenzo_phone.config`:

```bash
PATCHED=1 driver/kenzo/build_kenzo_usb.sh
mkdir -p out/kenzo/patched
cp ~/k/kenzo-src/kenzo-usb/out/arch/arm64/boot/Image.gz out/kenzo/patched/Image.gz
```

What `build_kenzo_usb.sh` does: downloads the Escrima `pie-jackfix` kernel source, bypasses the Python 2 `gcc-wrapper.py`, applies `driver/kenzo/apply_3_10_shims.py` to Realtek `r8152.c` and `compatibility.h`, merges `driver/kenzo/kenzo_usbnet.config`, and runs `make` with `HOSTCFLAGS=-fcommon`.

Expected output:

```text
-rw-r--r-- ... 9894075 ... out/arch/arm64/boot/Image.gz-dtb
```

`out/kenzo/patched/Image.gz` holds the kernel only (no appended DTB) for repacking.

Rollback: `rm -rf ~/k/kenzo-src` (host only).

## Step 4: Repack the boot image with stock ramdisk and DTB

Requires `magiskboot` (default `$HOME/k3/bin/magiskboot`, or pass `MAGISKBOOT=/path/to/magiskboot`):

```bash
scripts/repack_kenzo_boot.sh out/kenzo/stock_boot.img out/kenzo/patched/Image.gz out/kenzo/boot_kenzo_usbeth.img
sha256sum out/kenzo/boot_kenzo_usbeth.img
```

Expected output:

```text
INFO: Stock boot has appended DTB (...); replacing kernel only with ... and keeping stock kernel_dtb.
INFO: Output size 67108864 / 67108864 bytes (verified BoardConfig BOARD_BOOTIMAGE_PARTITION_SIZE) -> OK: out/kenzo/boot_kenzo_usbeth.img
```

Rollback: `rm -f out/kenzo/boot_kenzo_usbeth.img` (`stock_boot.img` is never modified).

## Step 5: Dry-run from RAM (`fastboot boot`) and test the dongle

Boot the repacked image into RAM **without flashing**:

```bash
adb reboot bootloader
fastboot boot out/kenzo/boot_kenzo_usbeth.img
```

Expected output:

```text
Sending 'boot.img' (65536 KB) OKAY
Booting OKAY
```

Once Android boots (~28 s), enable wireless adb over USB (`adb tcpip 5555`), unplug USB, plug in the RTL8153B dongle via OTG, and check:

```bash
adb connect <phone-ip>:5555
adb shell "uname -v"
adb shell "cat /sys/module/r8152/version"
adb shell "dmesg | grep -E '0bda|cdc_ether|r8152|eth0' | tail -n 15"
adb shell "ip addr show eth0"
```

Expected output:

```text
#2 SMP PREEMPT ...
v2.22.1 (2026/06/03)
r8152 1-1:1.0 eth0: v2.22.1 (2026/06/03)
r8152 1-1:1.0 eth0: carrier on
    inet 192.168.1.xxx/24 ... eth0
```

Verify connectivity: `adb shell "ping -c 3 8.8.8.8"` returns `0% packet loss`, and `adb shell "ip route get 8.8.8.8"` routes via `eth0`. Note: on `kenzo` with `cdc_ether` built in, `cdc_ether` may briefly bind config 2 before `r8152` resets the device to config 1 and registers `eth0`. Also note that Wi-Fi may stop answering reliably while `eth0` is up, so use `adb connect <eth0-ip>:5555` over Ethernet.

Rollback: `adb reboot` (reboots straight back to the untouched stock `boot` partition).

## Step 6: Flash permanently (only after Step 5 passes)

Confirm the `sha256sum` of `out/kenzo/boot_kenzo_usbeth.img` matches Step 4, then flash:

```bash
adb reboot bootloader
fastboot flash boot out/kenzo/boot_kenzo_usbeth.img
fastboot reboot
```

Expected output:

```text
Sending 'boot' (65536 KB) OKAY
Writing 'boot' OKAY
```

Note: `fastboot` may print a harmless warning `skip copying boot image avb footer (boot partition size: 0, boot image size: 67108864)` on `kenzo`.

After cold boot (~32 s), verify the new kernel is active, then plug in the dongle and verify `eth0`:

```bash
adb shell "uname -v"
adb shell "cat /sys/module/r8152/version"
adb shell "dmesg | grep -E '0bda|r8152|eth0' | tail -n 10"
```

Expected output:

```text
#2 SMP PREEMPT ...
v2.22.1 (2026/06/03)
r8152 1-1:1.0 eth0: carrier on
```

(On the Redmi Note 3 reference run, cold boot, `r8152` v2.22.1 presence, and dongle link-up in ~3 s were verified on the permanently flashed kernel at 01:13 IST; `iperf3` throughput was measured on the identical RAM-booted image and not re-run after flashing.)

Rollback:

```bash
adb reboot bootloader
fastboot flash boot out/kenzo/stock_boot.img
fastboot reboot
```

## Building for another phone

For another phone without module support, you will need its exact kernel source, `/proc/config.gz`, kernel-version shims (see `driver/kenzo/` for 3.10), and boot partition size / `magiskboot` repack check. See [PORTING.md](PORTING.md) and [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md).
