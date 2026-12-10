# Android USB Ethernet Driver (RTL8153B)

Purpose: patches, build scripts, and guides to get Realtek RTL8153B (`0bda:8153`) USB Ethernet dongles working on older Android kernels.

Older Android phones (3.x and 4.4 kernels) ship an outdated built-in `r8152` driver (`v1.08.3`) that fails on RTL8153B dongles with `Unknown version 0x6010`, or omit USB Ethernet drivers altogether. This repo builds Realtek's vendor `r8152` driver (`v2.22.1`, GPL-2.0) either as a renamed loadable module (`r8152_rtk.ko` via Magisk) or built directly into a rebuilt kernel boot image.

## Works on

| Phone | SoC | Kernel / ROM | Route | Status |
|---|---|---|---|---|
| ASUS ZenFone Max Pro M2 (`X01BD`) | SDM660 | `4.4.261-perf+`, LineageOS 18.1 | Loadable module (`r8152_rtk.ko`) via Magisk | Verified incl. reboot (`eth0` at 1000 Mbit/s, DHCP) |
| Xiaomi Redmi Note 3 (`kenzo`) | Snapdragon 650 class (`msm8952`/`msm8956`) | `3.10.108` Escrima, LineageOS 18.1 unofficial | Rebuilt kernel (`r8152` v2.22.1 built-in) | Flashed and working: dongle links up in ~3 s on the flashed kernel; speed measured on the identical RAM-booted image |

## Headline results

- **ZenFone Max Pro M2 (USB 2.0 port):** ~215 Mbit/s (`iperf3` 4-stream: ~212 Mbit/s down / ~218–219 Mbit/s up; 1-stream: 179 down / 222 up).
- **Redmi Note 3 (USB 2.0 port):** ~90 Mbit/s down / ~74 Mbit/s up (4-stream; 1-stream: 65.5 down / 62.7 up).
- **Redmi Note 3 Wi-Fi comparison (2.4 GHz 802.11n):** ~40 Mbit/s (~43 down / ~38 up) — Ethernet is ~2x faster.
- **Driver tuning (ZenFone):** the best variant gave only about +5% in one direction (226 vs ~216 Mbit/s sending), so the plain driver is kept. See [docs/TUNING_PLAN.md](docs/TUNING_PLAN.md) and [docs/RESULTS.md](docs/RESULTS.md).

## Quick start A: phone with module support (ZenFone route)

For rooted phones with `CONFIG_MODULES=y` and matching kernel source. Full guide: [docs/QUICKSTART_ZENFONE.md](docs/QUICKSTART_ZENFONE.md).

1. Pull phone config: `adb exec-out "su -c 'zcat /proc/config.gz'" > configs/phone.config`
2. Build kernel once in WSL/Linux for `Module.symvers`, then build module:
   `KERNEL_DIR=~/k/kernel OUT_DIR=~/k/kernel/out TOOLCHAIN=~/k SRC_DIR=~/k/r8152 scripts/build_r8152_module.sh`
3. Test-load manually (`MSYS_NO_PATHCONV=1` on Git Bash):
   `adb push out/r8152_rtk.ko /data/local/tmp/ && adb shell "su -c 'insmod /data/local/tmp/r8152_rtk.ko'"`
4. Plug in dongle and verify `eth0`; for boot persistence, copy [magisk/r8152_rtk/](magisk/r8152_rtk/) plus your `r8152_rtk.ko` into `/data/adb/modules/r8152_rtk/` on the phone and reboot (details in the quick-start guide).

## Quick start B: phone without module support (Redmi route)

For phones with `CONFIG_MODULES` off (or unmatchable CRCs) and an unlocked bootloader. Full guide: [docs/QUICKSTART_KERNEL_FLASH.md](docs/QUICKSTART_KERNEL_FLASH.md).

1. Pull `/proc/config.gz` (`adb exec-out "zcat /proc/config.gz" > out/kenzo/kenzo_phone.config`) and back up stock `boot.img` via RAM-booted TWRP (`fastboot boot twrp.img`, `dd` `/dev/block/bootdevice/by-name/boot`, record `sha256sum`).
2. Build patched kernel with `r8152` v2.22.1 built in: `PATCHED=1 driver/kenzo/build_kenzo_usb.sh`
3. Copy `Image.gz` (kernel only, no DTB) to `out/kenzo/patched/Image.gz` and repack with stock ramdisk, cmdline, and DTB:
   `scripts/repack_kenzo_boot.sh out/kenzo/stock_boot.img out/kenzo/patched/Image.gz out/kenzo/boot_kenzo_usbeth.img`
4. Dry-run from RAM first (`fastboot boot out/kenzo/boot_kenzo_usbeth.img`), test dongle, then `fastboot flash boot out/kenzo/boot_kenzo_usbeth.img`.

## Is my phone a candidate?

- [ ] **Dongle ID & symptom:** Realtek `0bda:8153`, and `dmesg` shows `r8152 ...: Unknown version 0x6010` (or no `r8152` driver present).
- [ ] **Module support:** `zcat /proc/config.gz | grep CONFIG_MODULES` shows `=y` (use Route A) or not set (use Route B).
- [ ] **USB host support:** `adb shell pm list features | grep android.hardware.usb.host` prints `feature:android.hardware.usb.host`.
- [ ] **Root / Bootloader:** Magisk root for Route A; unlocked bootloader (`fastboot oem device-info` shows `Device unlocked: true`) for Route B.

## Safety

- **Back up your stock boot image first** (with `sha256sum`) before flashing anything.
- **Never wipe `userdata`**; only touch the `boot` partition when using Route B.
- **Always run `fastboot boot <image>` before `fastboot flash boot <image>`** so a bad kernel recovers on a simple reboot.
- **Rollback:** Route A — create the file `/data/adb/modules/r8152_rtk/disable` (from adb or TWRP) and reboot. Route B — `fastboot flash boot stock_boot.img`.

## Repo layout

```text
├── configs/
│   └── x01bd_phone.config          # Reference /proc/config.gz from ZenFone X01BD
├── driver/
│   ├── r8152_rtk.patch             # Rename + 4.4 compat shims for Realtek r8152 v2.22.1
│   ├── kenzo/                      # Redmi Note 3 (3.10) built-in shims, config, build script
│   └── tuning/                     # T1/T2/T3 throughput experiment patches
├── magisk/r8152_rtk/               # Magisk module wrapper (module.prop, service.sh)
├── scripts/
│   ├── build_r8152_module.sh       # Build r8152_rtk.ko against prepared kernel tree
│   ├── build_r8152_tuning.sh       # Build T1/T2/T3 tuning variants
│   ├── ecm_bind.sh                 # Untested Stage 0 CDC-ECM fallback script
│   ├── extmod_prepare0.mk          # arm64 4.4 M= build workaround
│   └── repack_kenzo_boot.sh        # magiskboot repack keeping stock DTB/ramdisk/cmdline
├── docs/                           # Guides, logs, decisions, porting docs (see docs/INDEX.md)
├── LICENSE                         # GPL-2.0
└── NOTICE.md                       # Third-party and source-exclusion notice
```

## Honest limitations

- **USB 2.0 ceiling:** both tested phones have 480 Mbit/s micro-USB ports (gigabit speeds are impossible over USB 2.0).
- **Exact kernel match required:** a `.ko` or boot image built for one phone/kernel will not work on another.
- **Tuning gave ~5%:** T2/T3 gave ~4.6% gain from ZenFone (still ~200–226 Mbit/s, laptop was on Wi-Fi; wired-laptop retest pending).
- **Untested items:** `iperf3` speed test on Redmi after permanent flash (link-up verified after flash; speed numbers are from the identical RAM-booted image); wired-laptop throughput ceiling; long-run stability, suspend/resume, hot-replug after boot, charging while using OTG hub; other dongles/phones; Redmi audio/camera/GPS/modem on rebuilt kernel; `scripts/ecm_bind.sh`.

## License and credits

GPL-2.0. The Realtek `r8152` driver (`v2.22.1`) is copyright Realtek Semiconductor Corp. under GPL-2.0; this repository contains patches, scripts, and documentation only (no Realtek source or prebuilt `.ko` binaries). See [LICENSE](LICENSE) and [NOTICE.md](NOTICE.md).
