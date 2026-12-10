## Devlog
- At the start of a new session, read docs/OVERVIEW.md, docs/DECISIONS-INDEX.md and docs/TODO.md. Read nothing else from docs/ unless a specific ID is relevant.
- Do not redo, re-propose or reopen anything recorded in DECISIONS-INDEX.md unless I ask.
- Whenever one of these happens, immediately append ONE line to docs/.devlog-scratch.md using a shell append (echo >>). Never read or rewrite the scratch file during normal work:
  [TEST] <date> <short HEAD>[+dirty] `<exact command>` → PASS/FAIL/PARTIAL — <result line from output> — <board/hw rev/fw version>
  [DECISION] <date> <short HEAD> <what> — why: <reason> — rejected: <alternatives>
  [ISSUE] <date> <short HEAD> <title> — <one-line description>
  [FIXED] <date> <short HEAD> <ISS-ID or title> — evidence: <commit hash or the [TEST] that proves it>
  [FEATURE] <date> <short HEAD> <feature name> — <what now works>
  [TODO-BUILD] / [TODO-TEST] <date> <item>
- Before running /compact, append any events not yet logged.
