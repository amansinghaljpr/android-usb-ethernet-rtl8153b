# TODO

Purpose: remaining build and test tasks across the ZenFone Max Pro M2 (`X01BD`) and Redmi Note 3 (`kenzo`) ports.

<!-- devlog rules: read at the start of every new session. Cap 50 lines.
One line per item (max 120 chars); details live in a linked ISS-/DEC- entry.
When an item is done, remove it here and record it in PROGRESS.md. -->

## To build
- Publish `android-usb-ethernet-rtl8153b` to GitHub after owner review (DEC-005)
- Optional per-kernel release binaries / Magisk zip; port recipe to additional older phones

## To test
- Optionally re-run `iperf3` throughput on permanently flashed Redmi Note 3 kernel (link-up verified; T31 ran on RAM image)
- Retest ZenFone throughput with laptop on wired Ethernet for real USB 2.0 ceiling (~280-320 Mbit/s); see ISS-001
- Test hot-replug after boot, suspend/resume, long-run stability, and OTG-charge hub on both phones
- Test audio, camera, GPS, and modem on the rebuilt Redmi Note 3 kernel (see `docs/KENZO_PORT_PLAN.md`)
- Note: T23 tuning variants tested and rejected (`docs/TUNING_PLAN.md`, `~4.6%` from phone); reboot test on ZenFone PASSED
