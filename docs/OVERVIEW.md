# Overview

Purpose: concise architecture, hardware, commands, and current status for the `android-usb-ethernet-rtl8153b` project.

<!-- devlog rules: read at the start of every new session. Cap 60 lines.
Sections fixed: What it is / Hardware / Architecture (1-2 short paragraphs) / Build, flash, test (exact commands) /
Current state (2-3 lines) / Features (one line each, link to the PROGRESS.md section).
Edit a section only when an event changes it (new feature, architecture decision, changed command). Mark guesses "(verify)". -->

## What it is
Makes Realtek RTL8153B (`0bda:8153`) USB gigabit Ethernet dongles work on older Android phones whose kernel lacks newer chip revisions or USB Ethernet drivers. Repo holds patches, build scripts, a Magisk module, and docs under GPL-2.0 (DEC-005).

## Hardware
- Phone 1: ASUS ZenFone Max Pro M2 (`X01BD`), SDM660, LineageOS 18.1, kernel `4.4.261-perf+`, Magisk root, USB 2.0 (480 Mbit/s).
- Phone 2: Xiaomi Redmi Note 3 (`kenzo`), Snapdragon 650 class, LineageOS 18.1 unofficial, kernel `3.10.108` Escrima, unrooted, `CONFIG_MODULES` off, USB 2.0 (480 Mbit/s).
- Dongle: Realtek `0bda:8153` (RTL8153B, hw ver `0x6010`).

## Architecture
Route A (ZenFone, `CONFIG_MODULES=y`): Realtek `r8152` v2.22.1, renamed `r8152_rtk`, is built as a loadable module against the exact kernel source and `/proc/config.gz` (DEC-001) and loaded at boot by Magisk (`docs/QUICKSTART_ZENFONE.md`). Tuning variants T1/T2/T3 are documented in `docs/TUNING_PLAN.md` (T23 rejected, baseline kept).

Route B (Redmi Note 3, `CONFIG_MODULES` off): Realtek v2.22.1 + 3.10 shims replaces in-tree `r8152` directly in a rebuilt kernel (`docs/KENZO_PORT_PLAN.md`), repacked with stock ramdisk/DTB/cmdline via `magiskboot`, RAM-tested with `fastboot boot`, and flashed (`docs/QUICKSTART_KERNEL_FLASH.md`).

## Build, flash, test
```bash
scripts/build_r8152_module.sh                                # Route A: module build
MSYS_NO_PATHCONV=1 adb push out/r8152_rtk.ko /data/local/tmp/ # Git Bash needs MSYS_NO_PATHCONV=1
PATCHED=1 driver/kenzo/build_kenzo_usb.sh                    # Route B: 3.10 kernel build
scripts/repack_kenzo_boot.sh stock.img Image.gz boot_out.img # Route B: repack preserving stock DTB
fastboot boot boot_out.img                                   # Route B: RAM test before flash
```
Details: `README.md`, `docs/PORTING.md`, `docs/QUICKSTART_ZENFONE.md`, `docs/QUICKSTART_KERNEL_FLASH.md`.

## Current state
ZenFone `X01BD`: verified incl. Magisk reboot (~215 Mbit/s; T23 tuning gave ~4.6% from phone, rejected).
Redmi Note 3 `kenzo`: RAM-booted (~90/74 Mbit/s vs ~40 Mbit/s Wi-Fi) and flashed kernels verified (dongle `carrier on` ~3 s; `iperf3` not re-run after flash).

## Features
- `r8152_rtk` module + Magisk boot load (ZenFone): see `PROGRESS.md` "r8152_rtk driver" and "Magisk boot module"
- Throughput & T23 tuning (ZenFone): see `PROGRESS.md` "Throughput and tuning (ZenFone X01BD)"
- Built-in 3.10 kernel rebuild (Redmi Note 3): see `PROGRESS.md` "Built-in kernel rebuild (Redmi Note 3 / kenzo)"
