# Issues

Purpose: open and resolved technical issues tracked across the project.

<!-- devlog rules: IDs ISS-001, ISS-002, ... sequential. Never delete.
Move to Resolved only with a [FIXED] event citing a commit, or a [TEST] PASS that has the exact command and a result line;
record fixing commit + date. Otherwise it stays open (mark "untested" if a fix is claimed without evidence).
More than 30 Resolved: move the oldest to ARCHIVE.md, leave a one-line summary. Entry format:
### ISS-001 — title
- Opened: YYYY-MM-DD · Found at: abc1234
- Description: ...
- Status: open -->

## Open

### ISS-001 — iperf3 server on laptop unreachable from phone
- Opened: 2026-12-10 · Found at: 4bd74fc
- Description: connection timed out from phone to laptop iperf3 server, probably Windows Firewall; phone-as-server used instead. Laptop was on Wi-Fi, which may limit measured speed; wired-laptop retest pending.
- Status: open

## Resolved

### ISS-002 — Redmi Note 3 (kenzo) dongle not yet re-tested after permanent boot flash
- Opened: 2026-12-11 · Found at: working-tree
- Description: permanently flashed `boot_kenzo_usbeth.img` cold-booted OK with `r8152` v2.22.1 loaded (`uname -v` `#2 SMP PREEMPT Fri Dec 11 00:41:54 IST 2026`), and the dongle worked on the identical RAM-booted image (`fastboot boot`), but the dongle had not yet been plugged back in after the permanent flash.
- Resolution: verified at `2026-12-11 01:13 IST` (working-tree, T33) — owner plugged dongle in and confirmed working; `dmesg` at ~4 min uptime on flashed build `#2` showed `r8152 1-1:1.0 eth0` patents at 196.3 s, `link becomes ready` at 199.0 s, and `carrier on` at 199.05 s (~3 s link up). `iperf3` throughput was not re-run after flashing (T31 speeds are from the identical RAM-booted image).
- Status: resolved (2026-12-11 01:13 IST)
