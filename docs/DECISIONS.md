# Decisions

Purpose: architectural and project decisions (`DEC-001`–`DEC-005`) with context, rationale, and status.

<!-- devlog rules: open only for a specific ID. IDs DEC-001, DEC-002, ... sequential.
Never delete or reword old reasoning. To reverse: add a new entry, set the old status to "superseded by DEC-xxx",
and update DECISIONS-INDEX.md in the same run. Entry format:
### DEC-001 — title
- Date: YYYY-MM-DD · Commit: abc1234
- Decision: ...
- Why: ...
- Rejected: ...
- Status: active -->

### DEC-001 — Out-of-tree Realtek r8152 v2.22.1 as module r8152_rtk
- Date: 2026-12-10 · Commit: 4bd74fc
- Decision: Fix RTL8153B (0bda:8153, hw ver 0x6010) on ASUS X01BD (kernel 4.4.261-perf+) by building Realtek out-of-tree r8152 v2.22.1 renamed to r8152_rtk, built against the exact LineageOS kernel source (android_kernel_asus_sdm660 lineage-18.1 e26f265) plus the phone's /proc/config.gz. Planning subagent planned, AGY built the kernel, Sonnet built the module.
- Why: least risky path that gives a working eth0.
- Rejected: full kernel flash (riskier); cdc_ether ECM (built-in cdc_ether blacklists this id; built-in r8152 forces config 1).
- Status: active

### DEC-002 — Repo local-only for now, public GPL-2.0 later
- Date: 2026-12-10 · Commit: 4bd74fc
- Decision: Repo stays local at E:\android-usb-ethernet, to be made public under GPL-2.0 later (owner wants to share). Repo holds patch + scripts only, no .ko, no Realtek source.
- Why: owner wants to share with the world; Realtek source and binaries are kept out of the repo.
- Rejected: none stated.
- Status: superseded by DEC-005

### DEC-003 — Redmi Note 3 (kenzo): built-in Realtek v2.22.1 kernel rebuild + magiskboot repack
- Date: 2026-12-11 · Commit: working-tree
- Decision: Rebuild the 3.10.108 kernel (`AmolAmrit/Escrima_kernel_xiaomi_msm8956` `pie-jackfix`) with Realtek v2.22.1 replacing in-tree `r8152` (plus 3.10 shims and `#ifdef CONFIG_ACPI` stub) and `CONFIG_MODULES=y`, repack with `scripts/repack_kenzo_boot.sh` keeping stock ramdisk/cmdline/DTB, RAM-boot via `fastboot boot` first, then flash `boot` (never wiping `userdata`, stock boot backed up via RAM-booted TWRP).
- Why: stock kernel has `CONFIG_MODULES` off and no USB Ethernet drivers, so a loadable module is impossible.
- Rejected: loadable `.ko` (`CONFIG_MODULES` off); using tree `Image.gz-dtb` (DTB mismatch risk); wiping `userdata`.
- Status: active

### DEC-004 — Reject T23 throughput tuning variants; keep baseline r8152_rtk
- Date: 2026-12-11 · Commit: working-tree
- Decision: Tested T1/T2/T3 (`docs/TUNING_PLAN.md`) in T23; rejected against >240 Mbit/s target (T2/T3 gave ~+4.6% from phone, no gain to phone, laptop on Wi-Fi) and restored baseline `r8152_rtk.ko`.
- Why: bottleneck is outside the driver (laptop Wi-Fi and/or USB 2.0 overhead).
- Rejected: shipping T2/T3 as default without a wired-laptop retest.
- Status: active

### DEC-005 — Prepare repository for public GitHub release as android-usb-ethernet-rtl8153b
- Date: 2026-12-11 · Commit: working-tree
- Decision: Rewrite README and update all docs for public release as `android-usb-ethernet-rtl8153b` ("Android USB Ethernet Driver (RTL8153B)") under GPL-2.0, keeping patches/scripts/docs only (no Realtek source or `.ko` binaries) and removing all private identifiers.
- Why: owner requested preparing the repo for public GitHub release.
- Rejected: keeping docs local-only and single-device scoped.
- Status: active
