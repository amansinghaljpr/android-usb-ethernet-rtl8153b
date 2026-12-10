<!-- devlog rules: IDs ISS-001, ISS-002, ... sequential. Never delete.
Move to Resolved only with a [FIXED] event citing a commit, or a [TEST] PASS that has the exact command and a result line;
record fixing commit + date. Otherwise it stays open (mark "untested" if a fix is claimed without evidence).
More than 30 Resolved: move the oldest to ARCHIVE.md, leave a one-line summary. Entry format:
### ISS-001 — title
- Opened: YYYY-MM-DD · Found at: abc1234
- Description: ...
- Status: open -->
# Issues

## Open

### ISS-001 — iperf3 server on laptop unreachable from phone
- Opened: 2026-12-10 · Found at: 4bd74fc
- Description: connection timed out from phone to laptop iperf3 server, probably Windows Firewall; phone-as-server used instead. Laptop was on Wi-Fi, which may limit measured speed; wired-laptop retest pending.
- Status: open

## Resolved
