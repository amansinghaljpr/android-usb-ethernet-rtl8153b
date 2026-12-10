# kenzo (Redmi Note 3) USB ethernet: kernel port plan

Status: stock and patched kernel images BUILT and checked on the build host. Nothing flashed, nothing booted.
Phone was touched read-only only (adb shell reads, one `/proc/config.gz` pull). No reboot, flash, wipe or write.

## 1. Phone facts (read-only adb, 192.168.1.6:5555)

| Item | Value |
|------|-------|
| Kernel | `3.10.108-Escrima-X28-Kamui-LightningBlade-PurpleLightning` (`#1 SMP PREEMPT Wed Aug 25 11:40:36 IST 2021`) |
| Compiler line | `gcc version 6.4.1 20171012 (Linaro GCC 6.4-2017.11)` |
| ROM | `lineage_kenzo-userdebug 11 RQ3A.210805.001.A1 eng.nasim.20210807.140836 test-keys` (LineageOS 18.1) |
| Board | `ro.board.platform=msm8952`, `ro.product.cpu.abi=arm64-v8a` |
| Config | `/proc/config.gz` readable with shell user. Saved as `out/kenzo/kenzo_phone.config` (4226 lines) |
| Modules | `CONFIG_MODULES` NOT set (confirmed). `/proc/modules` absent. A `.ko` cannot load, so a kernel rebuild is the only route |
| USB net | `CONFIG_USB_USBNET`, `CONFIG_USB_RTL8152`, `CONFIG_USB_NET_CDCETHER` all NOT set |
| Root | none (`uid=2000 shell`). `/dev/block/bootdevice/by-name/boot` and `/proc/cmdline` are permission denied |
| adb | `persist.sys.usb.config=adb`, `ro.secure=1`, `ro.debuggable=1` |
| Bootloader lock | NOT visible through getprop (`ro.boot.flash.locked`, `ro.boot.verifiedbootstate` empty). Must be checked with `fastboot oem device-info` (main session, see 6) |

Correction to the brief: the phone reports `msm8952` as its platform, but the public kenzo tree found is an
`msm8956` (Snapdragon 650-class) tree. The brief said Snapdragon 617 `msm8952`. Treat the SoC family as unconfirmed.

## 2. Kernel source

No LineageOS repo for this build was reachable. `LineageOS/android_kernel_xiaomi_msm8952` gave no lineage-18.1 branch
(the probe was refused), and the search found no source that mentions `Escrima`, `Kamui` or `LightningBlade` in a LineageOS repo.

Closest public source: the Escrima kernel by AmolAmrit, which carries the exact same LOCALVERSION string (`-Escrima-X28-Kamui-LightningBlade-PurpleLightning`) and `SUBLEVEL = 108`.

| Branch (repo `AmolAmrit/Escrima_kernel_xiaomi_msm8956`) | Head commit | Head date | Notes |
|---|---|---|---|
| `pie-jackfix` (**used**) | `3428df76160d` | 2020-02-25 | newest of the X28 set |
| `pie-revert2` | `5f2d6ef9cf8e` | 2019-12-29 | X28 |
| `pie-revert3` | `a276ce0c3e46` | 2020-02-21 | X28 |
| `queencake` | `19f20c2a957a` | 2019-10-22 | X28, Android 10 line |

- All four trees have `SUBLEVEL=108`, `CONFIG_LOCALVERSION="-Escrima-X28-Kamui-LightningBlade-PurpleLightning"` and `lineageos_kenzo_defconfig`.
- Phone `olddefconfig` against each gives zero option changes, so the config cannot pick the branch.
- None of the four is dated 2021-08, so **the source is NOT the exact LOS 18.1 eng.nasim tree.** Driver internals (Qualcomm drivers, WLAN, DT) may differ. This is the main risk.
- Download: `https://codeload.github.com/AmolAmrit/Escrima_kernel_xiaomi_msm8956/tar.gz/refs/heads/pie-jackfix` (129 MB). The git clone was too slow here.

The kernel release string of the built image is identical to the phone (`3.10.108-Escrima-X28-Kamui-LightningBlade-PurpleLightning`), but this only proves the LOCALVERSION, not the source.

## 3. Toolchain

- Linaro GCC 6.4.1 2017.11 aarch64 is NOT downloadable now: `releases.linaro.org/.../6.4-2017.11/` no longer serves the file (HTML page returned).
- Used the LineageOS 4.9 prebuilt already in WSL: `aarch64-linux-android-gcc` (GCC 4.9.x 20150123) in `~/k/gcc64`, and `arm-linux-androideabi-gcc` in `~/k/gcc32`. Host gcc 11.4.
- Two gcc fixes in WSL only: the LineageOS `aarch64-linux-android-gcc` is a Python wrapper, replaced with the real `real-*` binary.

## 4. Build fixes (2019-2020 Escrima tree under a 2026 host)

| Problem | Fix (build env only, recorded in `driver/kenzo/build_kenzo_usb.sh`) |
|---|---|
| `python2` needed by `scripts/gcc-wrapper.py` (py2 `print`) | Makefile `CC = $(REAL_CC)` (drops the warning-filter wrapper; warnings are no longer filtered) |
| Host `dtc` `multiple definition of yylloc` (gcc 10+) | `HOSTCFLAGS=-fcommon` (as PORTING.md) |
| Parallel build race in `scripts/mod` | none needed with the above; `scripts` built fine |

## 5. Builds

### 5a. Stock (phone config, no changes beyond 4)
- `out/kenzo/stock/Image.gz-dtb`: 9,522,744 bytes, sha256 `251522f3510597c4d465f773471ffd31e2b02193d6bb72a9e55233b521956a3d`
- `out/kenzo/stock/Image.gz` (kernel only, no DTB), `out/kenzo/stock/stock.config`, `out/kenzo/stock/SHA256SUMS`
- Compiles clean, `BUILD_EXIT=0`, 0 errors.

### 5b. Patched (`CONFIG_MODULES=y`, built-in USB networking, Realtek r8152 v2.22.1)
- `out/kenzo/patched/Image.gz-dtb`: 9,894,075 bytes, sha256 `acb97bf150704177fa5253d9891c1ca411909a2985b3f37a19e67d95b9fb8723`
- `out/kenzo/patched/Image.gz` (use this with the stock DTB, see 7), `patched.config`, `build.log`, `r8152.o`, `usbnet.o`, `cdc_ether.o`
- Config fragment: `driver/kenzo/kenzo_usbnet.config`:
  `CONFIG_MODULES=y`, `CONFIG_USB_USBNET=y`, `CONFIG_USB_NET_CDCETHER=y`, `CONFIG_USB_NET_CDC_NCM=y`,
  `CONFIG_USB_NET_AX8817X=y`, `CONFIG_USB_NET_AX88179_178A=y`, `CONFIG_USB_RTL8152=y`, `CONFIG_MODVERSIONS` and `MODULE_SIG` off.
- Driver: the Realtek v2.22.1 `r8152.c` + `compatibility.h` replace the in-tree file. Built-in (no rename needed, since no module is loaded). Stock Escrima `drivers/net/usb/r8152.c` is replaced.

3.10 changes to the Realtek source (`driver/kenzo/r8152_3.10_*.patch`, `driver/kenzo/apply_3_10_shims.py`):
1. `netif_trans_update()` shim and `in_compat_syscall()` -> `is_compat_task()` (for < 4.7; same as the 4.4 patch).
2. `dev_consume_skb_any` -> `dev_kfree_skb_any`, `skb_queue_len_lockless` -> `skb_queue_len` (< 4.7).
3. `strscpy` -> `strlcpy` (< 3.14).
4. ACPI guard: the Dell/Lenovo MAC passthrough (`rtl_mapt_read`, ACPI_TYPE_*) is wrapped in `#ifdef CONFIG_ACPI`, with a `-EOPNOTSUPP` stub. arm64 3.10 here has no ACPI types. Passthrough is disabled on this build (not needed for a plain dongle).
- Leftover warning only: `universal character names are only valid in C++ and C99` at `r8152.c:34050`. Harmless.

Verified in the image:
- `vmlinux` has `rtl8152_probe`, `rtl8152_driver`, `rtl8152_table`, `usbnet_probe`, `usbnet_disconnect`, `ax88179_bind`, and `r8152.o`, `usbnet.o`, `cdc_ether.o` objects were built.
- Strings: `v2.22.1 (2026/06/03)` and `Unknown version 0x%04x` (the message from the stock driver on 0x6010).
- NOT verified: the 0x6010 (RTL_VER_09) path at run time. That needs a boot and a dongle. The source has `RTL_VER_09` cases for 0x6010 (`r8152.c` lines ~4258-7168).

## 6. Phone-side steps (for the main session, in order)

1. Confirm bootloader unlock state (reboot to bootloader is needed, so this is a step, NOT run by me):
   `fastboot oem device-info` (look for `Device unlocked: true`). If locked, stop: flashing is out.
2. Get the stock boot image (root is not available; options, in order of ease):
   a. Official/unofficial LOS 18.1 zip for kenzo: extract `boot.img` (or `payload.bin` -> `boot`). The `eng.nasim.20210807` build is unofficial, not found published; check where the owner got it.
   b. TWRP (installed or booted once via `fastboot boot`, see subsection below): `adb shell dd if=/dev/block/mmcblk0p21 of=/sdcard/boot.img` (boot = mmcblk0p21 per `/dev/block/bootdevice/by-name/boot -> mmcblk0p21`), then `adb pull`. This needs TWRP, which needs an unlocked bootloader.
   c. `fastboot boot` of a recovery is not a pull. Without a), b) or a root shell, the boot image cannot be read from this phone.
   d. Read-only stat: `adb shell "ls -l /dev/block/mmcblk0p21"` (safe).
3. Unpack the stock image and record the header (no values verified yet). Use `magiskboot unpack boot.img` (or `unpackbootimg`). Keep: ramdisk, stock DTB, cmdline, base, pagesize, offsets.
   Unverified community values for kenzo: base `0x80000000`, pagesize `2048`, kernel offset `0x00008000`, ramdisk offset `0x01000000`, tags offset `0x00000100`. Cmdline is unknown.
4. Repack with the PATCHED kernel and the STOCK ramdisk/DTB/cmdline. Use `out/kenzo/patched/Image.gz` (kernel only). Do NOT use `Image.gz-dtb` from the source tree: its appended DTB is the tree's `kenzo-msm8956-mtp.dtb`, not the phone's.
   `magiskboot repack boot.img new-boot.img` after replacing `kernel` with the patched `Image.gz` (or `mkbootimg` with the stock args).
5. Dry-run first (writes nothing to the phone): `fastboot boot new-boot.img` (boots once, no flash). Check adb over wifi (`192.168.1.6:5555`) comes back and `ls /sys/bus/usb/drivers` lists `r8152`/`usbnet`.
6. Only if step 5 works, plug the dongle and check `dmesg | grep r8152` and `ls /sys/class/net`.
7. Flash only with the owner's OK: `fastboot flash boot new-boot.img`. Keep the stock `boot.img` as a file on the PC first.

### Boot image acquisition via TWRP (fastboot boot, non-persistent)

Use the verified recovery image in `out/kenzo/recovery/twrp-3.7.0_9-0-kenzo.img` (see `out/kenzo/recovery/README.txt`) after confirming the bootloader is unlocked (step 6.1):

1. Boot TWRP once into RAM (non-persistent, does not flash):
   `fastboot boot out/kenzo/recovery/twrp-3.7.0_9-0-kenzo.img`
2. In TWRP, open `adb shell`, verify the block symlink (`ls -l /dev/block/bootdevice/by-name/boot`; `mmcblk0p21` is the boot partition), and dump the stock boot image:
   `dd if=/dev/block/bootdevice/by-name/boot of=/tmp/boot_stock.img`
3. Pull to the PC and record its checksum:
   `adb pull /tmp/boot_stock.img out/kenzo/stock_boot_<date>.img`
   `sha256sum out/kenzo/stock_boot_<date>.img`
4. Repack with the patched kernel (keeps stock ramdisk, cmdline, and DTB; checks `BOARD_BOOTIMAGE_PARTITION_SIZE=67108864`):
   `scripts/repack_kenzo_boot.sh out/kenzo/stock_boot_<date>.img out/kenzo/patched/Image.gz out/kenzo/new_boot.img`
5. Test the repacked image non-persistently:
   `fastboot boot out/kenzo/new_boot.img`

Fallback if TWRP does not boot on this ROM/firmware, or `adb` in recovery has no root: reboot cleanly back to stock (nothing was flashed) and use the other options in section 6.2 — extract `boot.img` (or `payload.bin` -> `boot`) from the `eng.nasim.20210807` LineageOS 18.1 ROM zip from the owner, or use a compatible root shell / recovery build.

## 7. Risks and recovery

| Risk | Impact | Mitigation |
|---|---|---|
| Source is not the exact LOS 18.1 kernel | Boot loop, broken Wi-Fi/camera/modem | `fastboot boot` test first; keep stock boot.img |
| Wrong DTB or cmdline in repack | Boot fails | Use the stock DTB and cmdline from the phone's own boot.img |
| `CONFIG_MODULES` now on | Changes module loading; harmless for a built-in build | Keep, as requested |
| Bootloader locked | Cannot `fastboot boot`/`flash` at all | Check step 6.1 first |
| Userdata wipe | adb debugging setting lost (earlier phone lost adb after a wipe) | NEVER wipe userdata. Only boot/recovery writes |
| Phone unreachable | No adb | Wi-Fi adb at 192.168.1.6:5555 must be up before any flash; `fastboot boot` leaves the stock boot untouched |

Recovery:
- A `fastboot boot` test leaves flash storage alone: reboot the phone and it is back on the stock kernel.
- If the flash fails, restore the stock `boot.img`: `fastboot flash boot stock-boot.img`, or from TWRP.
- Stock kernel/SHA: `out/kenzo/stock/SHA256SUMS`.

Control path check before any flash: `adb -s 192.168.1.6:5555 shell getprop sys.boot_completed` and `adb devices` must show the phone. `persist.sys.usb.config=adb` is currently set.

## 8. Rooting option (convenience only)

Magisk patch of the new boot image: `magiskboot` repacks `kernel`+`ramdisk`. Use Magisk's patched boot only after the plain patched kernel boots (step 5). A Magisk-patched boot changes the ramdisk, so the stock ramdisk must be backed up first.

## 9. Files

- `driver/kenzo/kenzo_usbnet.config`: config fragment
- `driver/kenzo/apply_3_10_shims.py`: idempotent 3.10 edits to the Realtek sources (verified to reproduce the build sources, except one blank line)
- `driver/kenzo/r8152_3.10_r8152.c.patch`, `driver/kenzo/r8152_3.10_compatibility.h.patch`: the diffs
- `driver/kenzo/kenzo_build_env_Makefile.patch`: build-env Makefile change
- `driver/kenzo/build_kenzo_usb.sh`: reproducible build (`PATCHED=0|1`), WSL
- `out/kenzo/kenzo_phone.config`: phone config (git-ignored)
- `out/kenzo/stock/`, `out/kenzo/patched/`: images, configs, logs (git-ignored)

Not committed, not pushed.
