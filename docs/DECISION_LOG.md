# Decision log

Purpose: every decision made on 2026-12-10 and 2026-12-11, with context, options, choice, reasons, trade-offs, consequences and whether it was verified.

Decisions D1–D16 are dated 2026-12-10 (IST); D17–D24 are dated 2026-12-11 (IST). The short list in [DECISIONS.md](DECISIONS.md) (`DEC-001`–`DEC-005`) is the devlog summary; this file is the full version.

## Options ranked by the initial plan

Private planning notes (outside this repo) ranked three stages:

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
- Constraint: prepared for public GitHub release as `android-usb-ethernet-rtl8153b` (2026-12-11).

### D8. Use wireless adb and adb over Ethernet
- Context: the phone has one USB port and the dongle occupies it.
- Choice: `adb tcpip 5555` plus `adb connect 192.168.1.3:5555`; later `adb connect 192.168.1.108:5555` over eth0.
- Result: Wi-Fi did not drop on ZenFone (B20); both paths stayed up. (On Redmi Note 3, Wi-Fi stopped answering reliably while `eth0` was up, so adb stayed on Ethernet `192.168.1.108:5555`.)

### D9. Keep the Stage 0 ECM script, untested
- Choice: commit `scripts/ecm_bind.sh` (commit 25737cf, 22:55) although it was never run.
- Reason: it may serve phones whose kernel cannot take a module. Marked untested everywhere.

### D10. Worker choice
- Choice: research and planning subagent for planning; AGY / Gemini for the kernel build; Sonnet subagents for the module build and docs; main session for phone commands and verification.
- Note: agy was asked for high effort; the effort actually used was not verified (B14).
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

### D16. Do not commit, push or publish in the initial 2026-12-10 documentation pass
- Choice: docs only, local; the repo remained local until the owner approved (later superseded by D24 / `DEC-005`).

## Redmi Note 3 (kenzo), tuning, and public-release decisions (2026-12-11)

### D17. Kernel rebuild and flash on Redmi Note 3 (`kenzo`)
- Context: stock 3.10.108 kernel has `CONFIG_MODULES` off and no USB Ethernet drivers (`usbnet`, `cdc_ether`, `r8152`, `asix` all absent).
- Choice: rebuild the kernel with USB networking and Realtek v2.22.1 built-in (plus `CONFIG_MODULES=y` enabled for future flexibility).
- Reasons: a loadable `.ko` (ZenFone route) is impossible when `CONFIG_MODULES` is off.
- Verified: RAM-booted kernel worked (`eth0` up, DHCP, internet, iperf3); permanently flashed kernel cold-booted OK and dongle link-up verified (~3 s, 01:13 IST; `iperf3` not re-run after flash).

### D18. Built-in Realtek v2.22.1 replacing in-tree `r8152` on 3.10
- Choice: overwrite `drivers/net/usb/r8152.c` and `compatibility.h` with Realtek v2.22.1 and apply 3.10 shims (`driver/kenzo/apply_3_10_shims.py`: `netif_trans_update`, `in_compat_syscall`, `dev_consume_skb_any`, `skb_queue_len_lockless`, `strscpy`, and `#ifdef CONFIG_ACPI` stub for Dell/Lenovo MAC passthrough).
- Reasons: no driver rename (`r8152_rtk`) is needed when replacing the built-in driver directly.
- Verified: builds cleanly (one harmless C89/C99 universal character warning) and binds `0bda:8153` (`0x6010`) at runtime.

### D19. Closest public kernel source + phone's `/proc/config.gz`
- Context: exact unofficial 2021-08 ROM kernel source was not found; Linaro 6.4.1 toolchain is no longer hosted.
- Choice: use `AmolAmrit/Escrima_kernel_xiaomi_msm8956` branch `pie-jackfix` (`3428df76160d`, 2020-02-25) with LineageOS gcc 4.9 (`aarch64` + `arm`), `HOSTCFLAGS=-fcommon`, and the phone's `/proc/config.gz`.
- Trade-offs: internals may drift from the 2021 ROM kernel (mitigated by `fastboot boot` RAM test before flashing; audio/camera/GPS/modem remain untested).

### D20. Repack with `magiskboot` preserving stock DTB, ramdisk, and cmdline
- Choice: `scripts/repack_kenzo_boot.sh` swaps only the kernel (`out/kenzo/patched/Image.gz`), keeping the stock appended `kernel_dtb`, stock ramdisk, stock cmdline, and verifying the 64 MiB partition limit.
- Reasons: using the kernel tree's `Image.gz-dtb` risks DTB mismatch against the phone's bootloader/firmware.
- Verified: selftest passed and RAM/flash boots succeeded.

### D21. Non-persistent TWRP (`fastboot boot`) for stock boot backup
- Context: Redmi Note 3 had no root (`uid=2000`), so `/dev/block/mmcblk0p21` could not be read from Android shell.
- Choice: `fastboot boot` official TWRP 3.7.0_9-0 into RAM (non-persistent), `dd` stock `boot` and `recovery` to `/tmp`, pull to PC, and verify SHA-256.
- Verified: stock backups pulled and checksummed before any write.

### D22. Never wipe `userdata`; `fastboot boot` before `fastboot flash`
- Context: an earlier phone lost adb debugging after a wipe; flashing an unverified kernel risks bootloop.
- Choice: touch only `boot`, dry-run via `fastboot boot`, and flash only after RAM boot + dongle verification and owner approval.

### D23. Reject T23 driver tuning variants (baseline kept on ZenFone)
- Context: hypothesis that T2 (`COALESCE_HIGH` 500 us, `agg_buf_sz` 32768) raises USB 2.0 throughput >240 Mbit/s.
- Choice: tested T1, T2, T3 vs baseline in T23; rejected against the 240 Mbit/s criterion (T2/T3 gave ~+4.6% from phone, no gain to phone, laptop Wi-Fi still in path); restored baseline module.

### D24. Prepare documentation for public GitHub release (`DEC-005`)
- Context: owner requested publishing the repository as `android-usb-ethernet-rtl8153b` ("Android USB Ethernet Driver (RTL8153B)").
- Choice: docs pass only (no `git commit` or `git push` yet); rewrite front page, add quickstarts, update all docs with Redmi Note 3 and T23 results, and sanitize all private identifiers.

## Alternatives not chosen (summary)

| Alternative | Why not chosen | Tested? |
|-------------|----------------|---------|
| Stage 0 CDC-ECM | owner wanted a reusable driver; module route succeeded first | No (script never run) |
| Full kernel flash (Stage 2) | riskier on phones with `CONFIG_MODULES=y` (used on Redmi Note 3 where `CONFIG_MODULES` is off) | Tested on Redmi Note 3 (`fastboot boot` + `fastboot flash`); not attempted on ZenFone (`Image.gz-dtb` built, never booted) |
| Mainline `r8152` backport | large per-kernel work; needs newer APIs | No |
| Hand-edit ID table to treat 0x6010 as 0x5c30 | Realtek rejected it in 2017 | No |
| `insmod -f` | `CONFIG_MODULE_FORCE_LOAD` not set | No |

Related: [PROJECT_REPORT.md](PROJECT_REPORT.md), [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [INDEX.md](INDEX.md).
