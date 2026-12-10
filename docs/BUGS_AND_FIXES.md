# Bugs and fixes

Purpose: every bug, failure and surprise from 2026-12-10 and 2026-12-11, with exact error text, root cause (confirmed or suspected), fix, status and time.

Times are IST. "(derived)" means ZenFone boot time plus dmesg uptime, accurate to about a minute. ZenFone boot was about 22:25:55. System configuration for all rows: see [ENVIRONMENT.md](ENVIRONMENT.md).

## A. Product bugs (the dongle and the build)

| ID | Symptom (exact text) | Root cause | Fix / workaround | Status | When |
|----|----------------------|-----------|------------------|--------|------|
| B1 | `r8152 1-1:1.0 (unnamed net_device) (uninitialized): Unknown version 0x6010` then `Unknown Device`; no `eth0` | CONFIRMED: built-in r8152 is v1.08.3 and does not know hardware version 0x6010 (RTL8153B, `RTL_VER_09`). Mainline support came in commit `65b82d696b9e` (Linux 4.13). | Load Realtek v2.22.1 as `r8152_rtk` ([driver/r8152_rtk.patch](../driver/r8152_rtk.patch)) | FIXED on ZenFone X01BD (module) and Redmi Note 3 (built-in, see B27); verified | first seen 22:38 (derived, uptime 722 s); again 23:19 (derived, uptime 3189 s); fixed 23:19 (derived, uptime 3233 s) |
| B2 | After `echo 2 > /sys/bus/usb/devices/1-1/bConfigurationValue` the value read back `1` and the same `Unknown version` error came back | CONFIRMED by observation that r8152 reprobed and forced config 1. Mechanism (r8152 matches the ECM interface and calls `usb_driver_set_configuration(udev,1)`) is from the Opus reading of the kernel source, NOT tested on the phone. | Second try with `drivers_autoprobe=0`: config 2 stuck (interfaces `1-1:2.0` class 02/06 and `1-1:2.1` class 0a/00 appeared with no driver). `autoprobe` was set back to 1 afterwards. | Worked around only to reach B3; ECM route abandoned | between about 22:38 and 22:42 (derived) |
| B3 | `echo 1-1:2.0 > /sys/bus/usb/drivers/cdc_ether/bind` returned rc=1, no dmesg line. Writing `0bda 8153 2` to `cdc_ether/new_id` returned rc 0 but bind still failed. | SUSPECTED (from Opus reading of source, NOT tested): built-in `cdc_ether` lists `0bda:8153` ECM with `driver_info = 0`, so `usbnet_probe` returns `-ENODEV` and logs only at debug level ("blacklisted"). | Planned (NOT RUN) fix: `echo "0bda 8153 2 0 0" > .../cdc_ether/new_id` so the generic CDC `driver_info` is used. Implemented as [scripts/ecm_bind.sh](../scripts/ecm_bind.sh), never executed because the module route worked first. | OPEN, untested alternative | between about 22:38 and 22:42 (derived) |
| B7 | AOSP gcc wrapper scripts failed to start (they use `#!/usr/bin/python`) | CONFIRMED: Ubuntu 22.04 has no `/usr/bin/python` | `ln -s python3 /usr/bin/python` in WSL | FIXED | during the kernel build, before 23:09 |
| B8 | `No rule to make target 'prepare0'` when building the module with `M=` | CONFIRMED: Android 4.4 `arch/arm64/Makefile` has `vdso_prepare: prepare0`, and `prepare0` is not defined for external-module builds | `MAKEFILES=scripts/extmod_prepare0.mk` defines an empty `prepare0` (`make -o` did not help) | FIXED, used by [scripts/build_r8152_module.sh](../scripts/build_r8152_module.sh) | module build, before 23:14 |
| B9 | Compile gaps in the Realtek driver on kernel 4.4: `netif_trans_update()` missing, `in_compat_syscall()` missing | CONFIRMED: both appeared after 4.4 (`netif_trans_update` in 4.7) | Shims in `compatibility.h`: own `netif_trans_update()`, and `in_compat_syscall()` mapped to `is_compat_task()` | FIXED | module build, before 23:14 |
| B10 | git warns `LF will be replaced by CRLF` | Windows autocrlf versus shell scripts written with LF | `.gitattributes` forces `eol=lf` for `*.sh` and the config (commit d7a12cf). README and other docs still show the warning. | FIXED for scripts; docs still warned | 22:55 |

## B. Process and tooling bugs

| ID | Symptom | Root cause | Fix / workaround | Status | When |
|----|---------|-----------|------------------|--------|------|
| B4 | `adb connect` to an earlier wireless adb target timed out, error 10060 | NOT diagnosed (device off or IP changed) | Ignored; wired adb used, then wireless adb to the ZenFone | Ignored | start of 2026-12-10 session |
| B5 | `adb push out/r8152_rtk.ko /data/local/tmp/` from Git Bash silently pushed to a mangled Windows-style path; `insmod` said "No such file or directory" | CONFIRMED: MSYS path conversion rewrites arguments that start with `/data` | `export MSYS_NO_PATHCONV=1` | FIXED | about 23:19 |
| B6 | `adb exec-out cat /proc/config.gz` gives a corrupted file | `exec-out` plus a binary stream (cause not further analysed) | `adb exec-out "su -c 'zcat /proc/config.gz'"`; result 5022 lines | FIXED | between 22:41 and 22:55 (inferred) |
| B11 | iperf3 with the laptop as server: `unable to connect to server: Connection timed out` (both directions tried) | SUSPECTED: Windows Firewall (NOT verified, firewall not changed) | Phone as server (`iperf3 -s -p 5202 -B 192.168.1.108`), laptop as client | WORKED AROUND; open as ISS-001 in [ISSUES.md](ISSUES.md) | about 23:20-23:46 |
| B12 | First reboot poll reported "boot completed" too early | CONFIRMED: the old adb session still answered | Verified later at 23:51:05 with `uptime` = "up 0 min" and the log line `23:50:45 insmod rc=0` | FIXED in the test method | 23:49:55-23:51:05 |
| B14 | agy-runner: high effort was requested in the brief, but the actual effort flag it used was not verified | Not checked | None. The build result was checked independently (kernel.release, Module.symvers, Image.gz-dtb). | UNVERIFIED | during build |
| B15 | `build.log` has 4 lines matching "error" | SUSPECTED: file names such as `error.o`; NOT individually inspected. The build exited 0, 0 lines with `warning:`. | None | OPEN (low risk) | 23:09 build |
| B19 | The devlog writer logged the iperf and IRQ tests as "untested (no command/result)" | Scratch notes lacked exact output | Real numbers are in [TEST_LOG.md](TEST_LOG.md) and [RESULTS.md](RESULTS.md). The wording in [PROGRESS.md](PROGRESS.md) was left as written. | Known inconsistency | 23:48 |
| B21 | [OVERVIEW.md](OVERVIEW.md), [TODO.md](TODO.md) and [PROGRESS.md](PROGRESS.md) previously said the reboot test was pending | They were written at commit f7c875e, before the 23:49:55 reboot test | Updated in the public-docs pass (2026-12-11) | FIXED | 2026-12-11 |

## C. Surprises and cosmetic items

| ID | What | Detail | Status |
|----|------|--------|--------|
| B16 | `r8152_rtk: loading out-of-tree module taints kernel.` | Expected for any out-of-tree module | Accepted |
| B17 | Patents notice in dmesg shows literal `\x0a\x09\x09` escapes: `This product is covered by one or more of the following patents:\x0a\x09\x09US6,570,884, US6,115,776, and US6,327,625.\x0a` | Realtek driver prints the string without expanding it | Cosmetic, not fixed |
| B18 | `modinfo` on this kernel prints no `name:` line | Normal on 4.4 | Cosmetic |
| B20 | Wi-Fi did NOT drop when Ethernet came up | Opus had predicted Wi-Fi might drop about 30 s later (Ethernet score 70 beats Wi-Fi). `192.168.1.3` adb stayed connected throughout. | Surprise, in the owner's favour |
| B22 | Moving the USB IRQ off CPU0 did not raise throughput | Hypothesis REJECTED, see [TEST_LOG.md](TEST_LOG.md) T20 | Closed |
| B23 | The two module builds (sonnet-helper first, then the script run) differ byte-wise | The build path is embedded | Expected, no action |
| B24 | `rmmod r8152_rtk` logged `Stop submitting intr, status -108` and RMNET messages `Kernel is trying to unregister eth0` | Appear on module unload (dmesg uptime 4882 s) | Seen during the live service.sh test; loading again worked; no action |
| B25 | `ethtool: inaccessible or not found` on the phone | The tool is not on the ROM | Speed read from sysfs instead |
| B26 | Derived-time mismatch: the dmesg line for `rmmod` (uptime 4882 s) derives to about 23:47:17, but `service.sh` logged `insmod rc=0` at 23:46:54 | The facts file says derived times are accurate to about a minute (boot time estimate) | Noted, not resolved |

Related: [DECISION_LOG.md](DECISION_LOG.md), [TEST_LOG.md](TEST_LOG.md), [INDEX.md](INDEX.md).

## D. Redmi Note 3 (kenzo) bugs and surprises (2026-12-11)

| ID | Symptom / detail | Root cause | Fix / workaround | Status | When |
|----|------------------|------------|------------------|--------|------|
| B27 | Stock kernel has `/proc/modules` absent and no USB Ethernet drivers in `/sys/bus/usb/drivers` | CONFIRMED: `CONFIG_MODULES`, `USB_USBNET`, `USB_NET_CDCETHER`, `USB_RTL8152`, `ASIX` all unset in `3.10.108` stock config | Full kernel rebuild with `r8152` v2.22.1 built in + `CONFIG_MODULES=y` | FIXED | 2026-12-11 ~00:10–00:42 |
| B28 | Exact ROM kernel source (`2021-08`) not found; `LineageOS/android_kernel_xiaomi_msm8952` had no `lineage-18.1` branch | Public source unavailable for this unofficial ROM build | Used closest public `AmolAmrit/Escrima_kernel_xiaomi_msm8956` (`pie-jackfix`, `2020-02-25`) + phone's `/proc/config.gz`; dry-run via `fastboot boot` | Mitigated; internals drift risk remains | 2026-12-11 |
| B29 | Linaro GCC 6.4.1 (`2017.11`) no longer downloadable from `releases.linaro.org` | Upstream archive URL returns HTML instead of tarball | Built with LineageOS GCC 4.9 (`aarch64` + `arm`), replacing Python wrapper with `real-*` binary | FIXED | 2026-12-11 |
| B30 | 3.10 build fails on 2026 host: `scripts/gcc-wrapper.py` requires Python 2; `dtc` fails with `multiple definition of yylloc` | Host has Python 3 and GCC 11.4 | `CC = $(REAL_CC)` in Makefile + `HOSTCFLAGS=-fcommon` (`driver/kenzo/build_kenzo_usb.sh`) | FIXED | 2026-12-11 |
| B31 | Realtek v2.22.1 fails to compile on 3.10 (`netif_trans_update`, `in_compat_syscall`, `dev_consume_skb_any`, `skb_queue_len_lockless`, `strscpy`, `acpi_object_type`) | Kernel 3.10 lacks newer networking/string helpers and arm64 3.10 has no ACPI types | `driver/kenzo/apply_3_10_shims.py` adds shims and wraps Dell/Lenovo MAC passthrough in `#ifdef CONFIG_ACPI` stub. Harmless universal character warning remains at `r8152.c:34050`. | FIXED | 2026-12-11 |
| B32 | `/dev/block/bootdevice/by-name/boot` and `/proc/cmdline` give `Permission denied` from Android shell | No root (`uid=2000`) on Redmi Note 3 | Booted TWRP 3.7.0_9-0 into RAM (`fastboot boot`) to pull stock `boot` (`mmcblk0p21`) and `recovery` (`mmcblk0p22`) | FIXED | 2026-12-11 00:51–00:52 |
| B33 | `adb reboot bootloader` from TWRP booted Android instead of fastboot; a background `fastboot boot` then fired on the next fastboot entry | TWRP reboot target behavior + stale background `fastboot` wait | No harm; test boot succeeded at 00:57:10; avoid leaving `fastboot` waiting across unrelated reboots | Noted | 2026-12-11 00:51–00:57 |
| B34 | Wireless adb does not persist across reboots on Redmi Note 3 | ROM behavior (`adb tcpip 5555` resets on reboot) | Re-run `adb tcpip 5555` over USB after each reboot | Workaround | 2026-12-11 |
| B35 | `fastboot flash boot` printed `skip copying boot image avb footer (boot partition size: 0, boot image size: 67108864)` | Harmless bootloader/fastboot message on non-AVB device | Cold boot verified OK; no action needed | Cosmetic | 2026-12-11 01:08:51 |
| B36 | Redmi Wi-Fi (`192.168.1.6`) stopped answering reliably while `eth0` (`192.168.1.108`) was up | Android network routing / Wi-Fi behavior with Ethernet active (unlike ZenFone B20) | Connected adb over Ethernet (`192.168.1.108:5555`) | Observed | 2026-12-11 ~01:02 |
| B37 | Redmi Ethernet throughput (~90 Mbit/s down / ~74 Mbit/s up) is less than half of ZenFone (~215 Mbit/s) | Cause NOT measured (suspects: legacy `msm_hsusb_host`, 3.10 kernel, CPU/USB power settings) | Still ~2x faster than Redmi Wi-Fi (~40 Mbit/s); cause uninvestigated | Open / unmeasured | 2026-12-11 ~01:05 |
| B38 | With `cdc_ether` built into Redmi 3.10 kernel, dongle initially bound as `cdc_ether` (config 2), then unregistered and `r8152` reset/bound it (config 1) | Built-in `r8152` v2.22.1 takes over cleanly; did not hit ZenFone's config-1 lockup against `cdc_ether` | None needed; `eth0` came up in ~3 s | Surprise (benign) | 2026-12-11 ~01:02 |
| B39 | `ping -I eth0` failed on unrooted Redmi shell (`SO_BINDTODEVICE` permission denied); stray mangled file left in repo root during recovery job | Unprivileged shell (`uid=2000`); tool command slip | Used default route (`ping 8.8.8.8` routed via `eth0`) and removed stray root file | Fixed / worked around | 2026-12-11 |
| B40 | Kernel-port worker reported it ran directly rather than invoking the background worker | Worker routing detail | Build outputs verified independently | Cosmetic | 2026-12-11 |
