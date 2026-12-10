<!-- devlog rules: open only for a specific ID. IDs DEC-001, DEC-002, ... sequential.
Never delete or reword old reasoning. To reverse: add a new entry, set the old status to "superseded by DEC-xxx",
and update DECISIONS-INDEX.md in the same run. Entry format:
### DEC-001 — title
- Date: YYYY-MM-DD · Commit: abc1234
- Decision: ...
- Why: ...
- Rejected: ...
- Status: active -->
# Decisions

### DEC-001 — Out-of-tree Realtek r8152 v2.22.1 as module r8152_rtk
- Date: 2026-12-10 · Commit: 4bd74fc
- Decision: Fix RTL8153B (0bda:8153, hw ver 0x6010) on ASUS X01BD (kernel 4.4.261-perf+) by building Realtek out-of-tree r8152 v2.22.1 renamed to r8152_rtk, built against the exact LineageOS kernel source (android_kernel_asus_sdm660 lineage-18.1 e26f265) plus the phone's /proc/config.gz. Opus planned, AGY built the kernel, Sonnet built the module.
- Why: least risky path that gives a working eth0.
- Rejected: full kernel flash (riskier); cdc_ether ECM (built-in cdc_ether blacklists this id; built-in r8152 forces config 1).
- Status: active

### DEC-002 — Repo local-only for now, public GPL-2.0 later
- Date: 2026-12-10 · Commit: 4bd74fc
- Decision: Repo stays local at E:\android-usb-ethernet, to be made public under GPL-2.0 later (owner wants to share). Repo holds patch + scripts only, no .ko, no Realtek source.
- Why: owner wants to share with the world; Realtek source and binaries are kept out of the repo.
- Rejected: none stated.
- Status: active
