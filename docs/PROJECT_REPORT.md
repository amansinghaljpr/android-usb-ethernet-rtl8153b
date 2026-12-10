# Android USB Ethernet Driver (RTL8153B): project report

Purpose: one detailed account of what was built, how it works, who did what, and where the project stands (state at 2026-12-10, about 23:51 IST).

## 1. Executive summary

- Problem: a Realtek RTL8153B USB LAN dongle (`0bda:8153`) gives no network on an ASUS ZenFone Max Pro M2 (LineageOS 18.1, kernel 4.4.261-perf+). The built-in r8152 v1.08.3 prints `Unknown version 0x6010` / `Unknown Device`.
- Fix: Realtek's own r8152 v2.22.1 built as an out-of-tree module `r8152_rtk`, against the exact LineageOS kernel source and the phone's own config, loaded by a Magisk module.
- Result: `eth0` came up at 1000 Mbit/s, DHCP gave 192.168.1.108, ping to 8.8.8.8 had 0% loss (avg 11.4 ms), Android used it with no setup.
- Speed: about 180-222 Mbit/s over the phone's USB 2.0 port, measured with the laptop on Wi-Fi (so the true ceiling is not known).
- Persistence: reboot test PASSED at 23:51:05; the module loaded itself (`insmod rc=0` at 23:50:45). Not tested: other phones, other dongles, long runs, suspend, replug, charging, wired-laptop speed, the CDC-ECM alternative.

Owner goals: make the dongle work, make the fix reusable on many older phones, publish as a public GPL repo (not done yet, needs the owner's OK).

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
| Repo | `E:\android-usb-ethernet` (local git, branch `main`) | Six commits so far (see section 5). GPL-2.0 `LICENSE`, `NOTICE.md`. No remote. |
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
| Research and plan | Opus subagent (research and plan only; 8 min, 118k tokens, 36 tool uses) | `E:\ZenFone_MaxProM2\info\ethernet_kernel_plan.md`: kernel source, toolchain, chip facts, three stages |
| WSL install, clones, phone config pull | main session | WSL Ubuntu 22.04 on E:, `configs/x01bd_phone.config` |
| First build attempt | qwen-runner | stopped after 15 s with no result (B13); stopped by the main session at the owner's request |
| Verify clones and build the kernel | agy-runner (AGY / Gemini; high effort requested, actual effort not verified) | PASS, about 8 minutes, `Module.symvers`, `Image.gz-dtb` |
| Rename, patch, build module | sonnet-helper (3.7 min) | `r8152_rtk.ko`, `driver/r8152_rtk.patch`, build script; README and porting docs |
| Load test, connectivity, iperf3, IRQ experiment, Magisk install, reboot test | main session | see [TEST_LOG.md](TEST_LOG.md) |
| Devlog files (PROGRESS, ISSUES, DECISIONS, TODO, OVERVIEW) | devlog-writer | created in commit f7c875e |
| This documentation set | sonnet-based subagent from the main session | `docs/PROJECT_REPORT.md` and siblings |

Owner decisions: chose the new-driver route over ECM; approved the WSL install; asked for AGY first and Qwen only for mechanical work; stopped Qwen; approved the reboot; wanted a public GPL repo.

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
| Driver tuning | Not done |
| Full kernel flash path | Not attempted (kernel image built, never booted) |
| Public GitHub repo, release zip, per-kernel binaries | Not done; needs owner OK |
| Docs drift: OVERVIEW, TODO, PROGRESS say the reboot test is pending | Known (B21), not edited |

## 7. Next steps

1. Wired-laptop iperf3 retest to find the real USB 2.0 ceiling (expected about 280-320 Mbit/s, derived estimate, not measured). Check Windows Firewall for iperf3 (ISS-001).
2. Test replug after boot, suspend/resume, a long run, and charging with a hub.
3. Try other dongles and the owner's older phones; document each in the support matrix in [README.md](../README.md).
4. Optional driver tuning (RX/TX aggregation).
5. With the owner's OK: pick the repo name and visibility, publish, attach a Magisk module zip per kernel.
6. Decide whether to test `scripts/ecm_bind.sh` for phones that cannot load modules.

Related: [DECISION_LOG.md](DECISION_LOG.md), [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [ENVIRONMENT.md](ENVIRONMENT.md), [INDEX.md](INDEX.md).
