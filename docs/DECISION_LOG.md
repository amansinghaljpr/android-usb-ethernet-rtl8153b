# Decision log

Purpose: every decision made on 2026-12-10, with context, options, choice, reasons, trade-offs, consequences and whether it was verified.

All decisions are dated 2026-12-10 (IST). The short list in [DECISIONS.md](DECISIONS.md) (DEC-001, DEC-002) is the devlog summary; this file is the full version.

## Options ranked by the Opus plan

The plan is `E:\ZenFone_MaxProM2\info\ethernet_kernel_plan.md` (private, outside this repo). It ranks three stages:

| Stage | Method | Plan's view |
|-------|--------|-------------|
| 0 | No build: CDC-ECM mode via built-in `cdc_ether` and `new_id` `0bda 8153 2 0 0` | Try first; cost about nothing; works on almost any old phone with `cdc_ether`. Untested in the plan. |
| 1 | Out-of-tree vendor module `r8152_rtk.ko` built against the exact kernel source and phone config, loaded from a Magisk module | "The full-feature fix you can reuse"; safe, nothing flashed |
| 2 | Full kernel rebuild and flash (via `magiskboot`, `fastboot boot` first) | Only if `CONFIG_MODULES=n` or CRCs will not match |

The plan also rejected "option (a)": backport mainline `r8152.c` (needs newer APIs; a lot of work on 4.4, worse on 3.x). On delivery, the plan said the module route is the safest and most reusable and the full kernel route is a fallback.

Note: the facts file summarises the Opus ranking as "(1) out-of-tree module, (2) full kernel"; the plan file itself puts the no-build ECM stage first. The owner's choice (D1) skipped Stage 0.

## Decisions

### D1. Module route (Stage 1), not ECM first and not a kernel flash
- Context: dongle fails with `Unknown version 0x6010`. The ECM experiment failed (B2, B3). The owner has many older phones lacking support and wants reusable work.
- Options: (0) ECM via `scripts/ecm_bind.sh`; (1) vendor module; (2) full kernel flash.
- Choice: owner chose "option 2 (new kernel driver)", implemented as the module route.
- Reasons: no flash and no reboot risk; reversible with `rmmod` or a `disable` file; works on any phone with `CONFIG_MODULES=y`, which makes it reusable.
- Trade-offs: needs the exact kernel source and config because MODVERSIONS is on; one `.ko` per kernel.
- Consequence: it worked at 23:19 (derived). Verified (T15, T22).

### D2. Realtek vendor driver v2.22.1, not a mainline backport
- Options: backport mainline r8152 to 4.4; use vendor driver.
- Choice: vendor v2.22.1 (2026/06/03). Source commit `328eb09`.
- Reasons: supports RTL8153B/C/D and 8156; has `LINUX_VERSION_CODE` guards back to 2.6.x, so the same code can serve older phones; a backport is per-kernel work. Plan also notes that in 2017 Realtek rejected treating 0x6010 like 0x5c30, so no hand patch of the ID table.
- Trade-offs: needs two small shims (D3 patch) for 4.4.
- Verified: builds and runs on 4.4.261 (T11, T15).

### D3. Rename module and USB driver to `r8152_rtk`
- Context: two usb_drivers named `r8152` cannot both register (`-EBUSY`).
- Choice: `MODULENAME` and Makefile `obj-m := r8152_rtk.o`, `r8152_rtk-objs := r8152.o` ([driver/r8152_rtk.patch](../driver/r8152_rtk.patch)).
- Reasons: the built-in driver fails probe with `-ENODEV` on 0x6010; the driver core then tries the next matching driver, our module. This ordering comes from the Opus kernel-source reading and was confirmed in practice (T15).
- Also in the patch: `netif_trans_update()` shim and `in_compat_syscall()` mapped to `is_compat_task()` (B9).
- Verified.

### D4. Build against the phone's own `/proc/config.gz` and the exact LineageOS source and toolchain
- Context: MODVERSIONS=y, no MODULE_SIG, no MODULE_FORCE_LOAD.
- Choice: kernel `android_kernel_asus_sdm660` lineage-18.1 `e26f265`, clang r383902b1, LineageOS gcc 4.9 aarch64 and arm32 (arm32 because `CONFIG_COMPAT_VDSO=y`), config from the phone.
- Reasons: `Module.symvers` CRCs must match or `insmod` says "disagrees about version". Checked by sorted non-comment diff (0 lines) and exact `kernel.release` match.
- Trade-off: a full kernel build (about 8 minutes) is needed once to produce `Module.symvers`.
- Verified: no "disagrees about version" at insmod (T15).

### D5. Build in WSL Ubuntu 22.04 on E:
- Options: WSL on E:, Docker Desktop, Codespace.
- Choice: WSL on E: (`E:\WSL\Ubuntu2204`). Owner approved the install.
- Reasons: C: was 93% full; Docker was not running and not needed; Codespace is slower (4 cores) and needs copy back.
- Verified: build passed (T10).

### D6. Persistence through a Magisk module, not by editing `/system`
- Choice: `/data/adb/modules/r8152_rtk` with `service.sh` that waits for `sys.boot_completed=1`, then `insmod` unless already in `/proc/modules`; log in `/data/local/tmp/r8152_rtk.log`.
- Reasons: survives reboot; user can disable it by creating `/data/adb/modules/r8152_rtk/disable`; Magisk safe mode also disables it.
- Trade-offs: depends on Magisk (an earlier phone project noted Magisk disables itself in charger mode; not tested here). The dongle must be plugged after the module loads, or replugged (replug not tested).
- Verified: reboot test PASS (T22).

### D7. Repo holds patch, scripts, docs and config only
- Choice: no Realtek source and no `.ko` in the repo; GPL-2.0 `LICENSE`, `NOTICE.md`.
- Reasons: GPL and size; the `.ko` is kernel-specific; planned as a public repo.
- Constraint: publishing needs the owner's OK on name and visibility. Not done.

### D8. Use wireless adb and adb over Ethernet
- Context: the phone has one USB port and the dongle occupies it.
- Choice: `adb tcpip 5555` plus `adb connect 192.168.1.3:5555`; later `adb connect 192.168.1.108:5555` over eth0. A Tailscale adb path from earlier work also existed. The plan advised using the Tailscale path for Ethernet tests because it expected Wi-Fi to drop.
- Result: Wi-Fi did not drop (B20); both paths stayed up.

### D9. Keep the Stage 0 ECM script, untested
- Choice: commit `scripts/ecm_bind.sh` (commit 25737cf, 22:55) although it was never run.
- Reason: it may serve phones whose kernel cannot take a module. Marked untested everywhere.

### D10. Worker choice
- Choice: Opus for research and plan only; agy-runner (AGY / Gemini) for the kernel build at the owner's request; sonnet-helper for the module build and docs; devlog-writer for devlog files; main session for phone commands and verification; Qwen reserved for mechanical jobs.
- What happened: qwen-runner was started first for downloads and build, stopped after 15 s with no result (B13), and the main session stopped it. Owner preferred AGY first, "a bit of sonnet", Qwen only for mechanical tasks. agy was asked for high effort; the effort actually used was not verified (B14).
- Verified: the build outputs were checked independently by the main session.

### D11. Read the config with `zcat`
- Choice: `adb exec-out "su -c 'zcat /proc/config.gz'"`. Plain `cat` of the `.gz` is corrupted (B6).

### D12. Use the phone as iperf3 server
- Context: laptop-as-server timed out (B11).
- Choice: phone runs `iperf3 -s -p 5202 -B 192.168.1.108`; firewall left unchanged.
- Trade-off: laptop was on Wi-Fi, so numbers may be Wi-Fi-limited.

### D13. Test an IRQ affinity hypothesis before any tuning
- Choice: state the hypothesis and criterion first (see [TEST_LOG.md](TEST_LOG.md) T20), then run. Result: rejected; no tuning was adopted; affinity reverted.

### D14. Reboot test only with owner OK
- Choice: ask first; owner gave OK with the dongle plugged. Rollback paths were known (`disable` file, Magisk safe mode, remote adb).

### D15. Force LF for shell scripts
- Choice: `.gitattributes` with `eol=lf` for `*.sh` and the config (commit d7a12cf), because scripts run on Android and in WSL.

### D16. Do not commit, push or publish in this documentation pass
- Choice: docs only, local; the repo remains local until the owner approves.

## Alternatives not chosen (summary)

| Alternative | Why not chosen | Tested? |
|-------------|----------------|---------|
| Stage 0 CDC-ECM | owner wanted a reusable driver; module route succeeded first | No (script never run) |
| Full kernel flash (Stage 2) | riskier (flash, reboot, root can be lost); only needed if CRCs mismatch or `CONFIG_MODULES=n` | No; `Image.gz-dtb` built but never booted |
| Mainline `r8152` backport | large per-kernel work; needs newer APIs | No |
| Hand-edit ID table to treat 0x6010 as 0x5c30 | Realtek rejected it in 2017 | No |
| `insmod -f` | `CONFIG_MODULE_FORCE_LOAD` not set | No |

Related: [PROJECT_REPORT.md](PROJECT_REPORT.md), [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [INDEX.md](INDEX.md).
