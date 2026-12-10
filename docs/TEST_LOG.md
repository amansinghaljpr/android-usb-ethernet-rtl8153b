# Test log

Purpose: chronological log of every test and observation on 2026-12-10, with command, exact result, verdict and system configuration.

All times IST (+05:30). Times marked "(derived)" are phone boot time (about 22:25:55) plus dmesg uptime, accurate to about a minute. Other times come from the PC clock.

Verdicts: PASS, FAIL, REJECTED (hypothesis disproved), UNTESTED, OBSERVATION.

## Configurations used

| Tag | Configuration |
|-----|---------------|
| CFG-A | Phone ASUS_X01BDA, LineageOS 18.1 (Android 11), kernel 4.4.261-perf+, Magisk 30.7, SELinux Enforcing, built-in r8152 v1.08.3, dongle Realtek 0bda:8153 (RTL8153B) in the phone's USB 2.0 port, router 192.168.1.1 |
| CFG-B | CFG-A plus module `r8152_rtk` (Realtek v2.22.1) loaded by hand with `insmod` |
| CFG-C | CFG-B loaded by the Magisk module `r8152_rtk` (service.sh) |
| CFG-PC | Windows 11 Pro laptop on Wi-Fi (192.168.1.8, Ethernet adapter disconnected), WSL Ubuntu 22.04.5, 16 cores |

Full details: [ENVIRONMENT.md](ENVIRONMENT.md).

## Chronological log

| # | Time | Test / command | Result (as recorded) | Verdict | Config |
|---|------|----------------|----------------------|---------|--------|
| T1 | start of session, time not recorded | `adb devices -l`; wireless adb to the old S23 | no devices; connect to 192.168.1.15:5555 timed out (error 10060). Owner said to ignore it and gave wired access (device ASUS_X01BDA). | OBSERVATION | CFG-A |
| T2 | not recorded, before 22:38 | `adb tcpip 5555` then `adb connect 192.168.1.3:5555` (phone wlan0 192.168.1.3/24) | connected | PASS | CFG-A |
| T3 | not recorded | Read `/proc/config.gz` and `pm` features | USB_RTL8152=y (built in, old), USB_NET_AX8817X=y, AX88179_178A=y, CDCETHER=y, NCM=y, RTL8150=y; DM9601, SMSC75xx, SMSC95xx, RNDIS_HOST not set; kernel 4.4.261-perf+; `android.hardware.usb.host` present. Prediction told to the owner: Realtek 815x and ASIX dongles should work. | UNTESTED (prediction, not verified on hardware; later proved wrong for RTL8153B with the built-in driver, see T5) | CFG-A |
| T4 | not recorded | Check with no dongle | no eth*, no USB device | OBSERVATION | CFG-A |
| T5 | about 22:38 (derived; dmesg uptime 722 s) | Dongle plugged in; dmesg | `usb 1-1: new high-speed USB device number 2 using xhci-hcd`; `New USB device found, idVendor=0bda, idProduct=8153`; `Product: USB 10/100/1000 LAN`; `Manufacturer: Realtek`; `usb 1-1: reset high-speed USB device number 2 using xhci-hcd`; `r8152 1-1:1.0 (unnamed net_device) (uninitialized): Unknown version 0x6010`; `... Unknown Device`. No eth0. A second reset and the same two error lines at uptime 770 s (about 22:38:45 derived); disconnect at uptime 971 s (about 22:42 derived). | FAIL (bug B1) | CFG-A |
| T6 | about 22:38 (derived) | `dumpsys usb` | vendor_id=3034 (0x0BDA), product_id=33107 (0x8153), version 31.1513; 2 configurations; config 1 vendor class 255/255, 3 endpoints (bulk in/out 512 bytes, interrupt in); config 2 with CDC interfaces | OBSERVATION | CFG-A |
| T7 | between about 22:38 and 22:42 (derived; exact time not recorded) | `echo 2 > /sys/bus/usb/devices/1-1/bConfigurationValue` | r8152 reprobed, forced the device back to config 1 (value read back 1), same `Unknown version` error | FAIL (bug B2) | CFG-A |
| T8 | between about 22:38 and 22:42 (derived; exact time not recorded) | `echo 0 > /sys/bus/usb/drivers_autoprobe`; set config 2; `echo 1-1:2.0 > /sys/bus/usb/drivers/cdc_ether/bind`; `0bda 8153 2` written to `cdc_ether/new_id` | config 2 stuck (interfaces `1-1:2.0` class 02/06, `1-1:2.1` class 0a/00, no driver); bind rc=1, silent, no dmesg line; `new_id` write rc 0 but bind still did not attach. autoprobe set back to 1. | FAIL (bug B3) | CFG-A |
| T9 | between 22:41 and 22:55 (inferred from commit times) | `adb exec-out "su -c 'zcat /proc/config.gz'"` | 5022 lines, `CONFIG_MODVERSIONS=y` count 1; saved as `configs/x01bd_phone.config` (committed 22:55, 25737cf) | PASS | CFG-A |
| T10 | finished 23:09 (start time not recorded) | Kernel build in WSL by agy-runner: `make ... olddefconfig` then full build (`-j16`) against phone config | exit 0, about 8 minutes, 0 warnings 0 errors per agy report. Own grep of `build.log`: 3803 lines, 0 `warning:`, 4 lines matching "error" (not inspected). kernel.release `4.4.261-perf+`; Module.symvers 555665 bytes; Image.gz-dtb 12751696 bytes (both 23:09). `olddefconfig` changed nothing vs the phone config (sorted non-comment diff = 0 lines). Only fix needed: `ln -s python3 /usr/bin/python`. `HOSTCFLAGS=-fcommon` not needed. | PASS | CFG-PC |
| T11 | before 23:14 | Module build by sonnet-helper (3.7 min), `make -C kernel O=out M=... modules` with `MAKEFILES=scripts/extmod_prepare0.mk` | `r8152_rtk.ko` 4868576 bytes; vermagic `4.4.261-perf+ SMP preempt mod_unload modversions aarch64`; alias `usb:v0BDAp8153*`; depends empty; 0 modpost `undefined!` warnings | PASS | CFG-PC |
| T12 | before 23:14 | `scripts/build_r8152_module.sh` from scratch | reproduced the `.ko`; the two builds differ byte-wise only because the build path is embedded. Commit cb5d651 at 23:14. | PASS | CFG-PC |
| T13 | about 23:19 (derived; uptime 3189 s) | Dongle plugged in again ("done plugged in please check"); dmesg | xhci re-init; `Unknown version 0x6010` / `Unknown Device` at uptime 3190 s | FAIL (same as T5, expected, module not yet loaded) | CFG-A |
| T14 | about 23:19 | `adb push out/r8152_rtk.ko /data/local/tmp/` in Git Bash, then `insmod` | push went to a mangled path; `insmod` said "No such file or directory". Fixed with `export MSYS_NO_PATHCONV=1` (bug B5). | FAIL then fixed | CFG-A |
| T15 | about 23:19:48 (derived; uptime 3233 s) | `insmod /data/local/tmp/r8152_rtk.ko` | rc=0. dmesg: `r8152_rtk: loading out-of-tree module taints kernel.`; `r8152_rtk 1-1:1.0 eth0: v2.22.1 (2026/06/03)`; `usbcore: registered new interface driver r8152_rtk`; `IPv6: ADDRCONF(NETDEV_UP): eth0: link is not ready`. About 3 s later (uptime 3236 s): `ADDRCONF(NETDEV_CHANGE): eth0: link becomes ready`, `eth0: carrier on`. No "disagrees about version" (MODVERSIONS CRCs matched). eth0 carrier 1, operstate up, speed 1000, MTU 1500, DHCP 192.168.1.108/24, router 192.168.1.1. EthernetTracker (filter `eth\d`, default interface eth0) picked it up with no configuration; `dumpsys ethernet` showed capabilities INTERNET etc. | PASS | CFG-B |
| T16 | about 23:20 | `ping -I eth0 -c3 192.168.1.1`; `ping -I eth0 -c3 8.8.8.8`; `ip route get 8.8.8.8`; `adb connect 192.168.1.108:5555` | 192.168.1.1: 0% loss, rtt min/avg/max/mdev 1.018/1.430/1.731/0.303 ms. 8.8.8.8: 0% loss, 10.735/11.436/11.964/0.531 ms. Route: via 192.168.1.1 dev eth0 table eth0 src 192.168.1.108. adb over Ethernet connected. Wi-Fi stayed up (bug list B20). | PASS | CFG-B |
| T17 | about 23:20-23:46 (not recorded precisely) | iperf3 with the laptop as server, phone as client | `unable to connect to server: Connection timed out`, both directions. Probably Windows Firewall (NOT verified, firewall not changed). | FAIL (workaround: phone as server) | CFG-B + CFG-PC |
| T18 | about 23:20-23:46 (not recorded precisely) | Phone as server `iperf3 -s -p 5202 -B 192.168.1.108`; laptop as client; 8 s runs unless noted | see table below | PASS (measurement) | CFG-B + CFG-PC |
| T19 | during a `-P 4 -R` run, about 23:20-23:46 | Bottleneck observations (phone `top`, sysfs, `/proc/interrupts`) | see section "Bottleneck observations" | OBSERVATION | CFG-B |
| T20 | after T19 | IRQ affinity experiment | see section "Hypothesis test" | REJECTED | CFG-B |
| T21 | 23:46:54 | Live Magisk module test: `rmmod r8152_rtk` (rc=0), then `sh service.sh` | log `Thu Dec 10 23:46:54 IST 2026 insmod rc=0`; eth0 came back with 192.168.1.108. dmesg at uptime 4882 s: `deregistering interface driver r8152_rtk`, `Stop submitting intr, status -108`, then `registered new interface driver r8152_rtk`, `carrier on` at 4885.94 s. | PASS | CFG-B (service.sh run by hand) |
| T22 | 23:49:55 reboot, checked 23:51:05 | Reboot persistence: `adb reboot` with dongle plugged | see section "Reboot persistence test" | PASS | CFG-C |

## iperf3 results (T18)

Laptop on Wi-Fi (192.168.1.8), phone eth0 at 1000 Mbit link, phone USB 2.0.

| Direction | Streams | Duration | Result |
|-----------|---------|----------|--------|
| laptop to phone | 1 | 8 s | 180 Mbit/s sender, 179 receiver (172 MBytes) |
| phone to laptop (`-R`) | 1 | 8 s | 224 sender, 222 receiver (214 MBytes) |
| laptop to phone | 4 (`-P 4`) | 8 s | 212 Mbit/s SUM receiver |
| phone to laptop (`-R`) | 4 | 8 s | 219 Mbit/s |
| phone to laptop (`-R`) | 4 | 10 s (later run) | 218 Mbit/s |

Caveat: the laptop was on Wi-Fi, so Wi-Fi may be the limiter. A wired-laptop retest is pending (NOT done).

## Bottleneck observations (T19)

Taken during a `-P 4 -R` run.

| Item | Observation |
|------|-------------|
| Phone CPU (`top`) | 800%cpu total, 626% idle (about 78% idle); 74% user, 65% sys, 6% irq, 21% sirq (of 800); iperf3 server 2.9% CPU |
| USB speed file | 480 (USB 2.0 high-speed, micro-USB port) |
| USB IRQ | GICv3 163 "dwc3, xhci-hcd:usb1", number 690; counted 175645 on CPU0 versus 3894 on CPU1 (all on CPU0) |
| Governor | `interactive`; cpu0-3 at 1843200 kHz, cpu4-7 at 1113600 kHz |
| Dongle power | MaxPower 140 mA (attributes 160) |
| Theory (not tested) | USB 2.0 practical cap about 280-320 Mbit/s for RTL8153; remaining limits likely laptop Wi-Fi and/or USB 2 protocol overhead |

## Hypothesis test: USB IRQ affinity (T20)

- Hypothesis: moving USB IRQ 690 off slow core 0 to cpu4-7 (`smp_affinity` = `f0`) raises throughput by 10-30%.
- Criterion: CONFIRM if throughput is above 240 Mbit/s.
- Result, 4 runs (alternating up and down): 213, 214, 212, 218 Mbit/s.
- Verdict: REJECTED. No run came near 240.
- Cleanup: affinity reverted to `ff`. The original value was not recorded, `ff` is assumed. Phone iperf3 servers and laptop iperf3 processes were killed (pgrep count 0).
- Consequence: the CPU is not the limit; remaining suspects are Wi-Fi and USB 2.0 overhead (not tested).

## Reboot persistence test (T22)

Source: reboot test dump. Config CFG-C, dongle plugged in during the reboot, owner gave OK.

| Step | Value |
|------|-------|
| Before reboot | phone uptime 1:24, eth0 present with the same MAC as before |
| `adb reboot` issued | 23:49:55 (PC clock) |
| First poll | falsely said "boot completed" (old session answered, bug B12) |
| Verified | 23:51:05, `uptime` = "up 0 min" |
| `/data/local/tmp/r8152_rtk.log` | `Thu Dec 10 23:46:54 IST 2026 insmod rc=0` (T21) and `Thu Dec 10 23:50:45 IST 2026 insmod rc=0` (after reboot, about 50 s after the reboot command) |
| `/proc/modules` | `r8152_rtk 300644 0 - Live 0x00` |
| Address | `inet 192.168.1.108/24 brd 192.168.1.255 scope global eth0` |
| Speed | 1000 |
| dmesg | `[   29.057128] r8152_rtk: loading out-of-tree module taints kernel.`; `[   29.390966] r8152_rtk 1-1:1.0 eth0: v2.22.1 (2026/06/03)`; `[   29.391057] usbcore: registered new interface driver r8152_rtk`; `[   30.782762] IPv6: ADDRCONF(NETDEV_UP): eth0: link is not ready`; `[   30.848711] ... link is not ready`; `[   33.001191] r8152_rtk 1-1:1.0 eth0: carrier on` |

Verdict: PASS, no manual step. Note: the module loaded at dmesg uptime 29 s (service.sh waits for `sys.boot_completed`, so the log line is later than the dmesg line).

## NOT tested

| Item | State |
|------|-------|
| Wired-laptop throughput (real USB 2.0 ceiling, expected about 280-320 Mbit/s) | NOT done |
| Driver tuning (RX aggregation and similar) | NOT done |
| Stage 0 CDC-ECM method (`scripts/ecm_bind.sh`) | NEVER RUN |
| Long-run stability (hours, days) | NOT tested |
| Suspend and resume with dongle | NOT tested |
| Hot-unplug and replug after boot (should work because the module registers a USB driver) | NOT tested |
| Charging while the dongle is used (single USB port; no OTG-plus-charge hub tested) | NOT tested |
| Other dongles (ASIX and others) | NOT tested |
| Other phones (the owner's older phones) | NOT tested |
| Fastboot or flash path (Stage 2), `fastboot boot` support on this bootloader | NOT attempted; behaviour unknown |
| Magisk charger-mode behaviour | NOT tested here; an earlier phone project noted Magisk disables itself in charger mode |
| Android Magisk "safe mode" and the `disable` file | NOT tested |
| Public repo release and per-kernel binaries | NOT done |
| Whether Magisk su allows `insmod` under Enforcing | in practice it worked (T15, T22); avc denials were not examined |

Related: [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [RESULTS.md](RESULTS.md), [INDEX.md](INDEX.md).

## T23: Driver tuning variants (2026-12-11, 00:20-00:25 IST)
Hypothesis: a longer RX aggregation timeout (T2: COALESCE_HIGH 250000 to 500000, TX agg_buf_sz 16384 to 32768) raises throughput 5-15% from the ~215 Mbit/s baseline. Win criterion: clearly above 240 Mbit/s. T1 (more URBs, expected 0-3%) and T3 (T1+T2+EEE/ALDPS off, expected about 0 for throughput) were also run.
Setup: phone iperf3 server on eth0 (192.168.1.108), laptop client on Wi-Fi, 8 s runs, 4 parallel streams, 3 runs per direction, module swapped with `rmmod r8152_rtk` and `insmod` (module name stays r8152_rtk). Laptop Wi-Fi still in the path (not wired).

| Variant | To phone (Mbit/s) | From phone (Mbit/s) |
|---|---|---|
| baseline | 198 202 208 | 219 217 213 |
| T1 | 196 205 206 | 217 216 214 |
| T2 | 220 212 196 | 226 226 226 |
| T3 | 192 196 194 | 225 226 226 |

Verdict: REJECTED against the 240 Mbit/s criterion. T2 and T3 give a small, consistent gain from the phone (about +4.6%: 226 vs about 216), no gain to the phone, and noisy results (T2 196-220). All variants sit at about 200-226, which suggests the limit is the laptop Wi-Fi and/or USB 2.0, not the driver. Baseline module restored afterwards. A wired-laptop retest is needed to separate them.
