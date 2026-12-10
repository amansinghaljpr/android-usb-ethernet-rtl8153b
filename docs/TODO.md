<!-- devlog rules: read at the start of every new session. Cap 50 lines.
One line per item (max 120 chars); details live in a linked ISS-/DEC- entry.
When an item is done, remove it here and record it in PROGRESS.md. -->
# TODO

## To build
- Optimise driver (RX/TX aggregation) for more speed; later
- Publish public GitHub repo (needs owner OK on name + visibility)
- Per-kernel release binaries; port recipe to older phones

## To test
- [DONE 2026-12-10 23:50] Reboot test passed: Magisk module loaded r8152_rtk, eth0 up. Still untested: hot-replug after boot, suspend/resume, long-run stability
- Retest throughput with laptop on wired Ethernet for real ceiling (USB 2.0 cap ~300 Mbit/s); see ISS-001
