# Active decisions

Purpose: one-line index of all currently active decisions (see [DECISIONS.md](DECISIONS.md) for full details).

<!-- devlog rules: read at the start of every new session. Cap 40 lines.
One line per ACTIVE decision: `DEC-001 — summary (max 120 chars)`. Remove superseded ones (they stay in DECISIONS.md).
Over the cap: merge related decisions into one line listing all their IDs. Never drop an active decision.
Do not reopen anything listed here unless the user asks. Details: grep the ID in DECISIONS.md. -->

DEC-001 — Build Realtek r8152 v2.22.1 as r8152_rtk against exact LineageOS kernel src on X01BD (Magisk module)
DEC-003 — Rebuild kenzo 3.10.108 kernel with built-in r8152 v2.22.1 + shims; repack stock DTB/ramdisk; fastboot boot first
DEC-004 — Reject T23 tuning variants (~+4.6% from phone, below 240 Mbit/s target); keep baseline r8152_rtk
DEC-005 — Prepare public GPL-2.0 repo android-usb-ethernet-rtl8153b (patches/scripts/docs only, privacy-clean)
