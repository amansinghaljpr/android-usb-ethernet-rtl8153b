# Documentation index

Purpose: one page that lists every document in this repo and the order to read them.

## Root files

| File | Description |
|------|-------------|
| [../README.md](../README.md) | Problem, fix, quick start, support matrix, safety, layout |
| [../LICENSE](../LICENSE) | GPL-2.0 license text |
| [../NOTICE.md](../NOTICE.md) | Third-party and license notice (Realtek source and .ko are not included) |
| [../CLAUDE.md](../CLAUDE.md) | Devlog rules for the coding assistant |

## Code and config

| File | Description |
|------|-------------|
| [../driver/r8152_rtk.patch](../driver/r8152_rtk.patch) | Rename plus two compatibility shims for Realtek r8152 v2.22.1 |
| [../scripts/build_r8152_module.sh](../scripts/build_r8152_module.sh) | Builds `r8152_rtk.ko` against a prepared kernel tree |
| [../scripts/extmod_prepare0.mk](../scripts/extmod_prepare0.mk) | Empty `prepare0` target for 4.4 arm64 `M=` builds |
| [../scripts/ecm_bind.sh](../scripts/ecm_bind.sh) | Untested CDC-ECM alternative |
| [../magisk/r8152_rtk/](../magisk/r8152_rtk/) | Magisk module files that load the driver at boot |
| [../configs/x01bd_phone.config](../configs/x01bd_phone.config) | Kernel config of the tested phone |

## Detailed docs (written 2026-12-10)

| File | Description |
|------|-------------|
| [PROJECT_REPORT.md](PROJECT_REPORT.md) | Summary, artifacts, architecture, who did what, status, next steps |
| [DECISION_LOG.md](DECISION_LOG.md) | Decisions D1-D16 with options, reasons and trade-offs |
| [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md) | Every bug, failure and surprise with cause and fix |
| [TEST_LOG.md](TEST_LOG.md) | Chronological tests, results, verdicts, not-tested list |
| [ENVIRONMENT.md](ENVIRONMENT.md) | Phone, dongle, network, PC, toolchain, versions |

## Short docs

| File | Description |
|------|-------------|
| [HOW-IT-WORKS.md](HOW-IT-WORKS.md) | Probing order, rename, exact-kernel rule, patch contents, ECM alternative |
| [PORTING.md](PORTING.md) | How to build for another phone |
| [RESULTS.md](RESULTS.md) | Hardware table, throughput, known limits |
| [OVERVIEW.md](OVERVIEW.md) | Devlog overview (the reboot line is out of date, see B21) |
| [DECISIONS.md](DECISIONS.md) / [DECISIONS-INDEX.md](DECISIONS-INDEX.md) | Devlog decisions DEC-001, DEC-002 |
| [ISSUES.md](ISSUES.md) | Devlog issues (ISS-001: iperf3 firewall and Wi-Fi) |
| [PROGRESS.md](PROGRESS.md) | Devlog progress by feature |
| [TODO.md](TODO.md) | Devlog to-do list (reboot item is done) |
| [ARCHIVE.md](ARCHIVE.md) | Devlog overflow (empty) |

`docs/raw/` holds private session dumps; it is git-ignored and not linked.

## How to read these

1. [../README.md](../README.md) for the idea.
2. [PROJECT_REPORT.md](PROJECT_REPORT.md) for the whole story.
3. [HOW-IT-WORKS.md](HOW-IT-WORKS.md) for the mechanism.
4. [DECISION_LOG.md](DECISION_LOG.md) for why.
5. [TEST_LOG.md](TEST_LOG.md) and [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md) for evidence.
6. [ENVIRONMENT.md](ENVIRONMENT.md) to compare with your own phone.
7. [PORTING.md](PORTING.md) to build for another phone.
