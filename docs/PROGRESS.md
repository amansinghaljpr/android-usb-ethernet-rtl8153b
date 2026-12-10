# Progress

Purpose: milestone log of verified builds, tests, and fixes for ZenFone Max Pro M2 (`X01BD`) and Redmi Note 3 (`kenzo`).

<!-- devlog rules: grouped by FEATURE/MILESTONE ("## SDIO link"), not by date; chronological inside each section.
Test entries keep exact command, result line, commit, environment (board/hw rev/fw) so they can be re-run:
- YYYY-MM-DD abc1234 TEST PASS `cmd` — result — env
A section over 40 lines: move the oldest entries to ARCHIVE.md, leave a one-line summary.
The marker below is updated to HEAD at the end of every /devlog run. -->

## r8152_rtk driver (ZenFone X01BD)
- 2026-12-10 4bd74fc TEST PASS `insmod /data/local/tmp/r8152_rtk.ko` — rc=0, dmesg `r8152_rtk 1-1:1.0 eth0: v2.22.1 (2026/06/03)`, eth0 carrier on, 1000 Mbit link, DHCP 192.168.1.108, ping 8.8.8.8 0% loss avg 11.4 ms via eth0 — ASUS X01BD, kernel 4.4.261-perf+, RTL8153B 0bda:8153 hw ver 0x6010
- 2026-12-10 4bd74fc FIXED build: Git Bash path mangling of /data/... in adb push (use MSYS_NO_PATHCONV=1)
- 2026-12-10 4bd74fc FIXED build: Android 4.4 arch/arm64 vdso_prepare needs prepare0 for M= builds; workaround scripts/extmod_prepare0.mk via MAKEFILES

## Throughput and tuning (ZenFone X01BD)
- 2026-12-10 4bd74fc TEST PASS `iperf3 -s -p 5202 -B 192.168.1.108` — laptop on Wi-Fi, 4 streams: ~212 Mbit/s down / ~219 Mbit/s up; 1-stream: 179 down / 222 up; CPU ~78% idle; USB 2.0 (480)
- 2026-12-10 4bd74fc TEST REJECTED USB IRQ 690 smp_affinity=f0 — 212-218 Mbit/s vs >240 Mbit/s target; reverted to ff
- 2026-12-11 f7c875e TEST REJECTED T23 tuning (`docs/TUNING_PLAN.md`) — T1/T2/T3 vs baseline (4 streams, Wi-Fi laptop): T2/T3 226 Mbit/s from phone (~+4.6% vs ~216) and 192-220 to phone; below 240 Mbit/s criterion; baseline restored

## Magisk boot module (ZenFone X01BD)
- 2026-12-10 4bd74fc FEATURE Magisk module magisk/r8152_rtk installed at /data/adb/modules/r8152_rtk; reboot test PASS 2026-12-10 23:50 IST (`insmod rc=0`, eth0 1000 Mbit/s, DHCP)

## Built-in kernel rebuild (Redmi Note 3 / kenzo)
- 2026-12-11 f7c875e FEATURE Rebuilt 3.10.108 kernel with Realtek v2.22.1 built-in + 3.10 shims (`docs/KENZO_PORT_PLAN.md`, `driver/kenzo/`), repacked with stock ramdisk/DTB/cmdline (`scripts/repack_kenzo_boot.sh`)
- 2026-12-11 f7c875e TEST PASS `fastboot boot boot_kenzo_usbeth.img` — RAM boot OK (~28 s), dongle `0bda:8153` bound `r8152` v2.22.1, eth0 1000 Mbit/s, DHCP 192.168.1.108, ping 8.8.8.8 0% loss avg 12.2 ms, iperf3 4-stream ~90 down / ~74 up (vs ~40 Mbit/s Redmi 2.4 GHz Wi-Fi)
- 2026-12-11 f7c875e TEST PASS `fastboot flash boot boot_kenzo_usbeth.img` — cold boot OK (~32 s), `r8152` v2.22.1 present; dongle verified 01:13 IST (`carrier on` ~3 s, dmesg 196.3–199.05 s; `iperf3` not re-run after flash; resolves ISS-002)

<!-- devlog-last-commit: f7c875e -->
