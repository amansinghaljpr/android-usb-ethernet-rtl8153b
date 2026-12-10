# Documentation index

Purpose: one page that lists every document in this repo and the order to read them.

## Root files

| File | Description |
|------|-------------|
| [../README.md](../README.md) | Front page: works-on table, headline results, quick starts, candidate checklist, safety, layout |
| [../LICENSE](../LICENSE) | GPL-2.0 license text |
| [../NOTICE.md](../NOTICE.md) | Third-party and license notice (Realtek source and `.ko` are not included) |
| [../CLAUDE.md](../CLAUDE.md) | Devlog rules for the coding assistant |

## Code and config

| File | Description |
|------|-------------|
| [../driver/r8152_rtk.patch](../driver/r8152_rtk.patch) | Rename plus two 4.4 compatibility shims for Realtek `r8152` v2.22.1 |
| [../driver/kenzo/](../driver/kenzo/) | Redmi Note 3 (3.10) built-in `r8152` v2.22.1 shims, config fragment, and build script |
| [../driver/tuning/](../driver/tuning/) | Throughput tuning patches (`t1.patch`–`t3.patch`) |
| [../scripts/build_r8152_module.sh](../scripts/build_r8152_module.sh) | Builds `r8152_rtk.ko` against a prepared kernel tree |
| [../scripts/build_r8152_tuning.sh](../scripts/build_r8152_tuning.sh) | Builds T1/T2/T3 tuning variants |
| [../scripts/extmod_prepare0.mk](../scripts/extmod_prepare0.mk) | Empty `prepare0` target for 4.4 arm64 `M=` builds |
| [../scripts/repack_kenzo_boot.sh](../scripts/repack_kenzo_boot.sh) | Repacks `kenzo` `boot.img` with `magiskboot`, keeping stock DTB/ramdisk/cmdline |
| [../scripts/ecm_bind.sh](../scripts/ecm_bind.sh) | Untested CDC-ECM alternative |
| [../magisk/r8152_rtk/](../magisk/r8152_rtk/) | Magisk module files that load `r8152_rtk.ko` at boot |
| [../configs/x01bd_phone.config](../configs/x01bd_phone.config) | Kernel config of the tested ZenFone `X01BD` |

## Quick starts and porting

| File | Description |
|------|-------------|
| [QUICKSTART_ZENFONE.md](QUICKSTART_ZENFONE.md) | Copy-paste module route (`CONFIG_MODULES=y`, ZenFone `X01BD`) |
| [QUICKSTART_KERNEL_FLASH.md](QUICKSTART_KERNEL_FLASH.md) | Copy-paste kernel rebuild & flash route (`CONFIG_MODULES` off, Redmi Note 3 `kenzo`) |
| [PORTING.md](PORTING.md) | How to build for another phone (both module and kernel-rebuild routes) |
| [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md) | Redmi Note 3 (`kenzo`) kernel port design, 3.10 shims, and recovery notes |
| [TUNING_PLAN.md](TUNING_PLAN.md) | USB 2.0 RX/TX tuning hypothesis, patches, and T23 results |

## Detailed logs and reports (2026-12-10 and 2026-12-11)

| File | Description |
|------|-------------|
| [PROJECT_REPORT.md](PROJECT_REPORT.md) | Summary, artifacts, architecture, work log, status, next steps |
| [DECISION_LOG.md](DECISION_LOG.md) | Decisions D1–D23 with options, reasons, and trade-offs |
| [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md) | Every bug, failure, and surprise with cause and fix |
| [TEST_LOG.md](TEST_LOG.md) | Chronological tests (T1–T34), results, verdicts, not-tested list |
| [ENVIRONMENT.md](ENVIRONMENT.md) | Both phones, dongle, network, build host, toolchains, versions |

## Short and devlog docs

| File | Description |
|------|-------------|
| [HOW-IT-WORKS.md](HOW-IT-WORKS.md) | Probing order, rename, exact-kernel rule, shims, built-in route, ECM alternative |
| [RESULTS.md](RESULTS.md) | ZenFone vs Redmi comparison table (incl. Wi-Fi), throughput, known limits |
| [OVERVIEW.md](OVERVIEW.md) | Devlog overview of both ports |
| [DECISIONS.md](DECISIONS.md) / [DECISIONS-INDEX.md](DECISIONS-INDEX.md) | Devlog decisions `DEC-001`–`DEC-005` |
| [ISSUES.md](ISSUES.md) | Devlog open issues (`ISS-001`, `ISS-002`) |
| [PROGRESS.md](PROGRESS.md) | Devlog progress by milestone |
| [TODO.md](TODO.md) | Devlog to-do list |
| [ARCHIVE.md](ARCHIVE.md) | Devlog overflow (empty) |

`docs/raw/` holds private session dumps; it is git-ignored and not linked.

## How to read these

1. [../README.md](../README.md) for the front page and works-on summary.
2. [QUICKSTART_ZENFONE.md](QUICKSTART_ZENFONE.md) or [QUICKSTART_KERNEL_FLASH.md](QUICKSTART_KERNEL_FLASH.md) to run it on a supported phone.
3. [PORTING.md](PORTING.md), [KENZO_PORT_PLAN.md](KENZO_PORT_PLAN.md), and [TUNING_PLAN.md](TUNING_PLAN.md) to adapt or tune for another device.
4. [PROJECT_REPORT.md](PROJECT_REPORT.md), [HOW-IT-WORKS.md](HOW-IT-WORKS.md), and [RESULTS.md](RESULTS.md) for architecture and numbers.
5. [TEST_LOG.md](TEST_LOG.md), [BUGS_AND_FIXES.md](BUGS_AND_FIXES.md), [DECISION_LOG.md](DECISION_LOG.md), and [ENVIRONMENT.md](ENVIRONMENT.md) for full evidence.
