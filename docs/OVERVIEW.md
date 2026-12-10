<!-- devlog rules: read at the start of every new session. Cap 60 lines.
Sections fixed: What it is / Hardware / Architecture (1-2 short paragraphs) / Build, flash, test (exact commands) /
Current state (2-3 lines) / Features (one line each, link to the PROGRESS.md section).
Edit a section only when an event changes it (new feature, architecture decision, changed command). Mark guesses "(verify)". -->
# Overview

## What it is
Makes Realtek RTL8153 USB gigabit Ethernet dongles work on older Android phones whose kernel lacks newer chip revisions.
Repo holds a patch, build scripts and a Magisk module; GPL-2.0 (DEC-002). Local-only for now.

## Hardware
- Phone: ASUS ZenFone Max Pro M2 (X01BD), SDM660, LineageOS 18.1, kernel 4.4.261-perf+, rooted with Magisk.
- Dongle: Realtek 0bda:8153 (RTL8153B, hw ver 0x6010). Phone USB port is USB 2.0 (480).

## Architecture
Built-in r8152 (v1.08.3) rejects hw ver 0x6010. Realtek out-of-tree r8152 v2.22.1, renamed r8152_rtk, is built
as a module against the exact LineageOS kernel source and the phone's /proc/config.gz (DEC-001). Android's
EthernetService then configures eth0 by DHCP. A Magisk module insmods it at boot.

## Build, flash, test
```
scripts/build_r8152_module.sh        # build module against prepared kernel tree (verify args)
scripts/extmod_prepare0.mk           # make workaround, passed via MAKEFILES
MSYS_NO_PATHCONV=1 adb push r8152_rtk.ko /data/local/tmp/   # Git Bash needs the env var
insmod /data/local/tmp/r8152_rtk.ko  # as root on phone
```
Details: README.md, docs/PORTING.md.

## Current state
Works on X01BD: eth0 up, 1000 Mbit link, DHCP, about 180-220 Mbit/s over USB 2.0.
Magisk boot-load installed and reboot-tested (PASS, 2026-12-10 23:50 IST, eth0 up with no manual step).

## Features
- Manual insmod gives working eth0: see PROGRESS.md "r8152_rtk driver (X01BD)"
- Throughput measurements: see PROGRESS.md "Throughput"
- Magisk boot module (reboot tested, PASS): see PROGRESS.md "Magisk boot module"
