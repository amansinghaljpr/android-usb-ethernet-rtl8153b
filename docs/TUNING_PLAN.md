# r8152_rtk tuning plan (USB 2.0 throughput)

Purpose: hypothesis, patches, and T23 test results for USB 2.0 throughput tuning variants (`T1`, `T2`, `T3`) on ZenFone X01BD.

Status: all three variants built, verified, and **measured on 2026-12-11 (T23 in [TEST_LOG.md](TEST_LOG.md))** — rejected against the 240 Mbit/s criterion (T2/T3 gave ~+4.6% from phone, baseline restored). Wired-laptop retest still pending.

## Why

RTL8153B (hw 0x6010, `RTL_VER_09`) on a USB 2.0 high-speed port measured 180-222 Mbit/s TCP each way, phone CPU about 78% idle, no errors or drops. The practical USB 2.0 bulk ceiling for this chip is about 280-320 Mbit/s, so there is room, but the source suggests the knob that matters is the RX aggregation timeout, not the URB count.

## What the source does for RTL_VER_09 (r8152.c, verified)

| Item | Value | Where | Effect |
|------|-------|-------|--------|
| `RTL8152_MAX_TX` | 4 | line ~812 | TX URBs in flight; 4 x 16 KB = 64 KB |
| `RTL8152_MAX_RX` | 10 | line ~813 | `rx_pending = 10 * MAX_RX` = 100 RX buffers of 32 KB (about 3.2 MB) |
| `agg_buf_sz` | 16384 | line ~1164 | TX aggregate size; `tx_qlen` is about 10 from it |
| `rx_buf_sz` | 32 KB | RTL_VER_09 ops init | RX aggregate size; order-3 pages |
| `USB_RX_EARLY_SIZE` | `(rx_buf_sz - reserved) / 8` | `r8153_set_rx_early_size` | size trigger, about 30 KB |
| `USB_RX_EARLY_TIMEOUT` | fixed 1264 ns | `r8153_set_rx_early_timeout` | tiny, not the limit |
| `USB_RX_EXTRA_AGGR_TMR` | `coalesce / 8` | same function | the real RX timeout for 8153B |
| `COALESCE_HIGH` | 250000 ns (250 us) | line ~616 | used when `udev->speed == HIGH` |
| `COALESCE_SLOW` | 524280 ns | line ~617 | the 16-bit register cap (65535 x 8 ns) |
| `eee_en` | true | RTL_VER_09 ops init | Ethernet PHY EEE |
| ALDPS | on | `rtl8153b_up` calls `r8153_aldps_en(tp, true)` | PHY power save |
| Runtime autosuspend | gated by `rtl8153b_runtime_enable` | `usb_enable_autosuspend` is commented out | no selective suspend by default |

Mechanism for the timeout: at 300 Mbit/s the link delivers about 37.5 KB per ms. The 30 KB size trigger needs about 0.8 ms to fill, but the 250 us timeout fires first. Each RX aggregate is therefore about 9 KB (about 19 packets of 512 bytes), which means about 3x more bulk IN transactions than a full 30 KB aggregate. Raising the timeout to 500 us allows about 19 KB per aggregate.

## Variants

| Variant | Patch | Change | Expected gain | Risk |
|---------|-------|--------|---------------|------|
| T1 | `driver/tuning/t1.patch` | `RTL8152_MAX_TX` 4 -> 8, `RTL8152_MAX_RX` 10 -> 16 | 0-3%. 64 KB in flight is already above the bandwidth-delay product of about 37 KB at 1 ms completion latency, so more URBs should not help. | RX pool grows from 3.2 MB to 5.1 MB of order-3 pages; allocation failure under fragmentation. |
| T2 | `driver/tuning/t2.patch` | `agg_buf_sz` 16384 -> 32768, `COALESCE_HIGH` 250000U -> 500000U | 5-15% if the RX timeout is the limit (fewer, larger IN transactions). TX aggregate doubling gives a few percent more. | +250 us RX latency on bursty traffic; `kmalloc` of 32 KB for each TX aggregate (order 3). |
| T3 | `driver/tuning/t3.patch` | T1 + T2, plus `eee_en` false (RTL_VER_09 branch), ALDPS off in `rtl8153b_up`, and `rtl8152_runtime_suspend` returns -EBUSY | About 0 for throughput. EEE and ALDPS only act at idle or on the PHY, and selective suspend is not enabled by default. Included to test whether power features matter. | Higher idle power draw; link wake latency may change. |

Note on the diffs: the worker also added `MODULE_INFO(name, MODULENAME);` to all three variants. The baseline `out/r8152_rtk.ko` has an empty `name` tag (verified with modinfo); the variants show `r8152_rtk`. This does not change loading, but it is one line beyond the minimal change.

## Build

`scripts/build_r8152_tuning.sh` (inside WSL Ubuntu-22.04): rebuilds the patched baseline into `out/tune/base`, checks scope (only `r8152.c` may differ), writes `driver/tuning/tN.patch`, builds each variant with the same make flags as `build_r8152_module.sh`, and checks vermagic, alias, name, and undefined symbols.

Outputs (git-ignored): `out/r8152_rtk_t1.ko`, `out/r8152_rtk_t2.ko`, `out/r8152_rtk_t3.ko`.

Verified: vermagic `4.4.261-perf+ SMP preempt mod_unload modversions aarch64`, alias `usb:v0BDAp8153` present (3 matches), name `r8152_rtk`, 0 `undefined!` in the three build logs.

## Load and revert on the phone (commands used in T23)

Only one module at a time, same name `r8152_rtk`:

    adb push out/r8152_rtk_t2.ko /data/local/tmp/
    adb shell su -c "rmmod r8152_rtk; insmod /data/local/tmp/r8152_rtk_t2.ko"
    adb shell dmesg | tail -n 5

Revert to the baseline:

    adb shell su -c "rmmod r8152_rtk; insmod /data/adb/modules/r8152_rtk/r8152_rtk.ko"

Do not modify `/data/adb/modules/r8152_rtk/` while testing. Test each variant with the same iperf3 runs as before (both directions, `-P 4`), 3 minutes steady state, and record the numbers in `docs/TEST_LOG.md`.

## Risks and open points

- Measured in T23 ([TEST_LOG.md](TEST_LOG.md)): T2/T3 gave ~+4.6% from the phone (226 vs ~216 Mbit/s), no gain to the phone, and failed the >240 Mbit/s criterion; baseline was restored.
- If all three land within noise of 200 Mbit/s, the limit is outside the driver: the laptop Wi-Fi side or USB 2.0 protocol overhead. A wired laptop test would separate them.
- `COALESCE_HIGH` is used only on HIGH-speed links; this does not affect USB 3.
- The 16-bit register cap is 524280 ns; T2 stays below it.
