<!-- devlog rules: grouped by FEATURE/MILESTONE ("## SDIO link"), not by date; chronological inside each section.
Test entries keep exact command, result line, commit, environment (board/hw rev/fw) so they can be re-run:
- YYYY-MM-DD abc1234 TEST PASS `cmd` — result — env
A section over 40 lines: move the oldest entries to ARCHIVE.md, leave a one-line summary.
The marker below is updated to HEAD at the end of every /devlog run. -->
# Progress

## r8152_rtk driver (X01BD)
- 2026-12-10 4bd74fc TEST PASS `insmod /data/local/tmp/r8152_rtk.ko` — rc=0, dmesg `r8152_rtk 1-1:1.0 eth0: v2.22.1 (2026/06/03)`, eth0 carrier on, 1000 Mbit link, DHCP 192.168.1.108, ping 8.8.8.8 0% loss avg 11.4 ms via eth0 (EthernetService picked it up) — ASUS X01BD, kernel 4.4.261-perf+, RTL8153B 0bda:8153 hw ver 0x6010
- 2026-12-10 4bd74fc FIXED build: Git Bash path mangling of /data/... in adb push (use MSYS_NO_PATHCONV=1)
- 2026-12-10 4bd74fc FIXED build: Android 4.4 arch/arm64 vdso_prepare needs prepare0 for M= builds; workaround scripts/extmod_prepare0.mk via MAKEFILES

## Throughput
- 2026-12-10 4bd74fc TEST untested (no command/result line in exact form): iperf3 phone as server, laptop on Wi-Fi, -P 4: laptop->phone 212 Mbit/s, phone->laptop 219 Mbit/s; single stream 180 / 222 Mbit/s; phone CPU ~78% idle; USB port speed 480 (USB 2.0)
- 2026-12-10 4bd74fc TEST untested (no command/result): USB IRQ 690 moved to cpu4-7 (smp_affinity f0): throughput unchanged 212-218 Mbit/s; hypothesis (+10-30%) rejected; reverted to ff

## Magisk boot module
- 2026-12-10 4bd74fc FEATURE Magisk module magisk/r8152_rtk (service.sh insmods after boot) installed at /data/adb/modules/r8152_rtk; manual run of service.sh after rmmod re-created eth0 with DHCP IP. Reboot test PASSED 2026-12-10 23:50 IST (module loaded at boot, eth0 1000 Mbit/s, DHCP).

<!-- devlog-last-commit: 4bd74fc -->
