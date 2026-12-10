# Android USB Ethernet Driver (RTL8153B): project report

Purpose: one detailed account of what was built, how it works, who did what, and where the project stands (updated 2026-12-11 IST).

## 1. Executive summary

- Problem: a Realtek RTL8153B USB LAN dongle (`0bda:8153`) fails on older Android phones: on the ASUS ZenFone Max Pro M2 (LineageOS 18.1, kernel 4.4.261-perf+), built-in `r8152` v1.08.3 prints `Unknown version 0x6010`; on the Xiaomi Redmi Note 3 (`kenzo`, LineageOS 18.1 unofficial, kernel 3.10.108), `CONFIG_MODULES` is off and all USB Ethernet drivers are absent.
- Fixes:
  1. **ZenFone Max Pro M2 (module route):** Realtek's `r8152` v2.22.1 built as an out-of-tree module `r8152_rtk`, loaded by a Magisk module. `eth0` came up at 1000 Mbit/s, DHCP gave 192.168.1.108, ping to 8.8.8.8 had 0% loss (avg 11.4 ms), and the reboot test PASSED (`insmod rc=0` at 23:50:45). Speed: ~180–222 Mbit/s (~215 Mbit/s typical, laptop on Wi-Fi, USB 2.0 port). Driver tuning (T1/T2/T3) gave ~4.6% (~5%) gain from the phone in T2/T3 and was rejected against the 240 Mbit/s target.
  2. **Redmi Note 3 (`kenzo`, kernel rebuild route):** Realtek `r8152` v2.22.1 (with 3.10 compatibility shims and `#ifdef CONFIG_ACPI` stub) built directly into a rebuilt 3.10.108 kernel repacked with the phone's stock ramdisk, cmdline, and DTB. On the identical RAM-booted image (`fastboot boot`), `eth0` came up at 1000 Mbit/s, DHCP 192.168.1.108, ping 8.8.8.8 avg 12.2 ms, speed ~90 Mbit/s down / ~74 Mbit/s up (vs ~40 Mbit/s on Redmi 2.4 GHz Wi-Fi). The kernel was then flashed permanently, cold-booted OK (`r8152` v2.22.1 present), and dongle link-up (~3 s to `carrier on`) was verified on the flashed kernel (01:13 IST); `iperf3` throughput was not re-run after flashing (speed numbers come from the identical RAM-booted image).

Owner goals: make the dongle work on multiple older phones, document both module and kernel-rebuild paths, and publish as a public GPL-2.0 GitHub repo (`android-usb-ethernet-rtl8153b`).

## 2. Artifacts

| Artifact | Path | What it does |
|----------|------|--------------|
| Driver patch | [driver/r8152_rtk.patch](../driver/r8152_rtk.patch) | Applies to Realtek r8152 v2.22.1. Renames module and driver to `r8152_rtk` (Makefile `obj-m := r8152_rtk.o`, `r8152_rtk-objs := r8152.o`, `MODULENAME`). Adds in `compatibility.h` a `netif_trans_update()` shim and `in_compat_syscall()` as `is_compat_task()` for kernels before 4.7. |
| Module build script | [scripts/build_r8152_module.sh](../scripts/build_r8152_module.sh) | Copies the pristine Realtek source, applies the patch, runs `make -C $KERNEL_DIR O=... M=... ARCH=arm64 CC=clang CLANG_TRIPLE=aarch64-linux-gnu- CROSS_COMPILE=aarch64-linux-android- CROSS_COMPILE_ARM32=arm-linux-androideabi- modules`, fails if modpost prints `undefined!`, copies `r8152_rtk.ko` to `out/`, prints modinfo. |
| Make workaround | [scripts/extmod_prepare0.mk](../scripts/extmod_prepare0.mk) | Empty `prepare0` target, passed with `MAKEFILES=`, because Android 4.4 arm64 `vdso_prepare` needs `prepare0`, which does not exist for `M=` builds. |
| Magisk module | [magisk/r8152_rtk/](../magisk/r8152_rtk/) (`module.prop`, `service.sh`) | `service.sh` waits for `sys.boot_completed=1`, then `insmod`s `r8152_rtk.ko` unless already loaded; logs to `/data/local/tmp/r8152_rtk.log`. A file `disable` in the module folder turns it off. The `.ko` is not in the module folder in the repo; it was copied to the phone. |
| ECM script (untested) | [scripts/ecm_bind.sh](../scripts/ecm_bind.sh) | Stage 0 alternative: adds `0bda 8153 2 0 0` to `cdc_ether/new_id`, loops every 2 s, and when the dongle appears sets `drivers_autoprobe=0`, switches to config 2, binds `cdc_ether`, restores autoprobe (also in a `trap`). Never run. |
| Phone kernel config | [configs/x01bd_phone.config](../configs/x01bd_phone.config) | 5022 lines from `zcat /proc/config.gz`; reference for matching builds. |
| Built module | `out/r8152_rtk.ko` (4868576 bytes, local build output) | vermagic `4.4.261-perf+ SMP preempt mod_unload modversions aarch64`. |
| Repo | Local git repo, branch `main` | Prepared for public GitHub release as `android-usb-ethernet-rtl8153b`. GPL-2.0 `LICENSE`, `NOTICE.md`. |
| Redmi kernel patches and build script | `driver/kenzo/` (`build_kenzo_usb.sh`, `apply_3_10_shims.py`, `kenzo_usbnet.config`, 3.10 patches) | Builds `kenzo` 3.10.108 kernel with Realtek v2.22.1 built-in and `CONFIG_MODULES=y`. |
| Boot repack script | [scripts/repack_kenzo_boot.sh](../scripts/repack_kenzo_boot.sh) | Unpacks stock `boot.img` with `magiskboot`, swaps kernel (`Image.gz`) while keeping stock DTB/ramdisk/cmdline, checks 64 MiB limit. |
| Tuning patches and script | `driver/tuning/` (`t1.patch`–`t3.patch`), [scripts/build_r8152_tuning.sh](../scripts/build_r8152_tuning.sh) | Builds T1/T2/T3 driver tuning variants (`out/r8152_rtk_tN.ko`, git-ignored). |
| Quickstart guides | [QUICKSTART_ZENFONE.md](QUICKSTART_ZENFONE.md), [QUICKSTART_KERNEL_FLASH.md](QUICKSTART_KERNEL_FLASH.md) | Step-by-step commands, expected outputs, and rollbacks for both routes. |
| WSL build env | Ubuntu 22.04 in `E:\WSL\Ubuntu2204`, work dir `~/k` | Holds clang, gcc32, gcc64, kernel, r8152 clones and the kernel `out/` tree. |
| Phone configuration | `/data/adb/modules/r8152_rtk/` (module.prop, r8152_rtk.ko, service.sh) | The installed Magisk module (root:root, `system_file` label). |
| Docs | [docs/](INDEX.md) | See the index. Raw session dumps are in `docs/raw` (private, git-ignored). |

## 3. Architecture: how the dongle gets bound

1. Boot: Magisk runs `service.sh` late. It waits for `sys.boot_completed=1`, then `insmod r8152_rtk.ko`. The module registers a USB driver named `r8152_rtk` (alias `usb:v0BDAp8153...`).
2. Plug-in: the USB core offers the dongle (`0bda:8153`, config 1, vendor class 255) to drivers with a matching ID.
3. The built-in `r8152` (v1.08.3) reads hardware version 0x6010, does not know it, logs `Unknown version 0x6010` and returns `-ENODEV`.
4. On `-ENODEV` the driver core tries the next matching driver: `r8152_rtk` (v2.22.1). It knows `0x6010` (`RTL_VER_09`, RTL8153B) and registers `eth0`.
5. The link comes up (about 3 s), carrier on.
6. Android's `EthernetTracker` (filter `eth\d`) sees `eth0` and runs DHCP; the interface becomes a network with INTERNET capability.

Why it needs care:
- A second USB driver named `r8152` would fail with `-EBUSY`, so the module is renamed.
- MODVERSIONS is on, so the module needs the exact `Module.symvers` CRCs. A one-time full kernel build against the phone's `/proc/config.gz` produces them. After that the module builds fast (3.7 minutes the first time including setup).
- In practice the order in step 3 and 4 was confirmed (T15 in [TEST_LOG.md](TEST_LOG.md)); the reasoning behind it came from the Opus reading of kernel source.

More: [HOW-IT-WORKS.md](HOW-IT-WORKS.md), [PORTING.md](PORTING.md).

## 4. Work process: who did what

| Step | Who | Result |
|------|-----|--------|
| Phone checks, wireless adb, config inspection, dongle test, ECM experiment | main session (Sonnet 5.5) | root cause 1 (B1); ECM blocked (B2, B3) |
| Research and plan | Opus subagent (research and plan only; 8 min, 118k tokens, 36 tool uses) | Private planning notes (outside repo): kernel source, toolchain, chip facts, three stages |
| WSL install, clones, phone config pull | main session | WSL Ubuntu 22.04 on E:, `configs/x01bd_phone.config` |
| Verify clones and build the kernel | agy-runner (AGY / Gemini; high effort requested, actual effort not verified) | PASS, about 8 minutes, `Module.symvers`, `Image.gz-dtb` |
| Rename, patch, build module | sonnet-helper (3.7 min) | `r8152_rtk.ko`, `driver/r8152_rtk.patch`, build script; README and porting docs |
| Load test, connectivity, iperf3, IRQ experiment, Magisk install, reboot test | main session | see [TEST_LOG.md](TEST_LOG.md) |
| Devlog files (PROGRESS, ISSUES, DECISIONS, TODO, OVERVIEW) | devlog-writer | created in commit f7c875e |
| This documentation set | sonnet-based subagent from the main session | `docs/PROJECT_REPORT.md` and siblings |

Owner decisions: chose the new-driver route over ECM; approved the WSL install; approved the ZenFone reboot test; approved Redmi kernel build and permanent flash; wanted a public GPL repo.

## 5. Timeline (2026-12-10, IST)

| Time | Event |
|------|-------|
| about 22:25 (derived) | phone last booted |
| about 22:38 (derived) | dongle plugged in, fails with `Unknown version 0x6010` |
| 22:41 | repo created, commit 4f7c993 |
| 22:55 | commits 25737cf (ECM script, config) and d7a12cf (LF) |
| 23:09 | kernel build output files written |
| 23:14 | commit cb5d651 (patch and build script) |
| about 23:19:48 (derived) | `insmod` works, eth0 up |
| 23:46:54 | Magisk service.sh live test |
| 23:47 | commit 4bd74fc (Magisk module) |
| 23:48 | commit f7c875e (docs, license, devlog) |
| 23:49:55 | reboot test started; 23:51:05 verified PASS |
| 2026-12-11 ~00:10–00:17 | Redmi Note 3 (`kenzo`) inspected via adb/fastboot; bootloader unlocked confirmed |
| 2026-12-11 00:20–00:25 | T23 tuning tests (T1/T2/T3) on ZenFone: T2/T3 ~+4.6% from phone, rejected against 240 Mbit/s |
| 2026-12-11 00:39–00:42 | Redmi stock and patched 3.10.108 kernels built cleanly in WSL |
| 2026-12-11 00:51–00:52 | RAM-booted TWRP (`fastboot boot`), backed up stock boot and recovery images with SHA-256 |
| 2026-12-11 00:57:10 | RAM-booted repacked `boot_kenzo_usbeth.img` (`fastboot boot`): booted OK (~28 s) |
| 2026-12-11 ~01:02–01:07 | Redmi dongle verified on RAM-booted image (`eth0` up, 1000 Mbit/s, DHCP, ~90/74 Mbit/s vs ~40 Mbit/s Wi-Fi) |
| 2026-12-11 01:08:51 | Flashed `boot_kenzo_usbeth.img` permanently (`fastboot flash boot`); cold boot OK (~32 s), `r8152` v2.22.1 active |
| 2026-12-11 01:13 | Dongle verified on permanently flashed Redmi kernel (`eth0` `carrier on` in ~3 s at uptime 196.3–199.05 s; `iperf3` not re-run) |

## 6. Status

| Item | Status |
|------|--------|
| Module builds for X01BD kernel 4.4.261-perf+ | Done, verified |
| eth0 up, 1000 Mbit link, DHCP, internet | Done, verified |
| Magisk boot persistence | Done, verified (reboot test) |
| Throughput about 180-222 Mbit/s | Measured (Wi-Fi laptop, so a lower bound) |
| IRQ affinity speed-up | Tried, rejected |
| Wired-laptop throughput | Not tested |
| CDC-ECM Stage 0 | Script written, untested |
| Hot replug after boot, suspend, long run, charge while in use | Not tested |
| Other dongles, other phones | Not tested |
| Driver tuning (ZenFone T23) | Tested, rejected (~4.6% gain from phone, baseline kept; see [TUNING_PLAN.md](TUNING_PLAN.md)) |
| Redmi Note 3 (`kenzo`) kernel rebuild & RAM boot | Done, verified (`eth0` up, 1000 Mbit/s, DHCP, ~90/74 Mbit/s vs ~40 Mbit/s Wi-Fi) |
| Redmi Note 3 permanent boot flash | Booted OK (`r8152` v2.22.1 present) and dongle link-up verified (~3 s, 01:13 IST); `iperf3` not re-run after flash (speeds from identical RAM-booted image) |
| Redmi audio, camera, GPS, modem, stability, tuning | Not tested |
| Public GitHub repo (`android-usb-ethernet-rtl8153b`) | Docs prepared for public release; no git commit/push yet |

## 7. Next steps

1. Optionally re-run `iperf3` throughput on the permanently flashed Redmi Note 3 kernel (link-up verified; speeds measured on identical RAM-booted image).
2. Wired-laptop iperf3 retest to find the real USB 2.0 ceiling (expected about 280–320 Mbit/s on ZenFone, derived estimate, not measured). Check Windows Firewall for iperf3 (ISS-001).
3. Test replug after boot, suspend/resume, a long run, and charging with a hub on both phones; exercise audio/camera/GPS/modem on the Redmi kernel.
4. Try other dongles and additional older phones; document each in the support matrix in [README.md](../README.md).
5. Publish `android-usb-ethernet-rtl8153b` to GitHub after owner review, and optionally attach a Magisk module zip per kernel.
6. Decide whether to test `scripts/ecm_bind.sh` for phones that cannot load modules.

Related: [DECISION_LOG.md](DECISION_LOG.md), [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [ENVIRONMENT.md](ENVIRONMENT.md), [INDEX.md](INDEX.md).
