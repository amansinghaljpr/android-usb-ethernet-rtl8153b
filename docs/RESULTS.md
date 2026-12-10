# Results

Purpose: measured Ethernet and Wi-Fi throughput, compatibility status, and known limits across tested devices (2026-12-10 and 2026-12-11).

## Device comparison

| Item | ASUS ZenFone Max Pro M2 (`X01BD`) | Xiaomi Redmi Note 3 (`kenzo`) |
|------|-----------------------------------|-------------------------------|
| SoC / platform | SDM660 | Snapdragon 650 class (`msm8952` / `msm8956`) |
| ROM / kernel | LineageOS 18.1, `4.4.261-perf+` | LineageOS 18.1 unofficial, `3.10.108` Escrima |
| Driver route | Loadable module `r8152_rtk.ko` (Magisk) | Rebuilt kernel (`r8152` v2.22.1 built-in) |
| Phone USB port | USB 2.0 (480 Mbit/s, `xhci-hcd`/`dwc3`) | USB 2.0 (480 Mbit/s, `msm_hsusb_host`) |
| Dongle | Realtek `0bda:8153` (RTL8153B, `0x6010`) | Same dongle (`0bda:8153`, RTL8153B) |
| Link / DHCP | 1000 Mbit/s, DHCP, internet OK | 1000 Mbit/s, DHCP, internet OK (RAM boot) |
| Persistence status | Reboot-tested PASS (Magisk `service.sh`) | Permanent flash booted OK and dongle link-up verified (~3 s, 01:13 IST); `iperf3` not re-run after flash (speeds measured on identical RAM-booted image) |
| Download (`iperf3` to phone, 4 streams) | ~212 Mbit/s (1-stream: 179 Mbit/s) | ~90 Mbit/s (87.7 / 95.1 / 89.3; 1-stream: 65.5) |
| Upload (`iperf3` from phone `-R`, 4 streams) | ~218–219 Mbit/s (1-stream: 222 Mbit/s) | ~74 Mbit/s (73.7 / 74.3 / 73.0; 1-stream: 62.7) |
| Wi-Fi comparison (`iperf3`, 4 streams) | Not measured | ~40 Mbit/s (2.4 GHz 11n: ~43 down / ~38 up; Ethernet is ~2x faster) |
| Driver tuning (T23) | ~+4.6% (~5%) from phone in T2/T3; rejected vs 240 Mbit/s | Not tested |

## Throughput notes

- **ZenFone Max Pro M2:** ~180–222 Mbit/s (~215 Mbit/s typical). The laptop was on Wi-Fi (`192.168.1.8`), so Wi-Fi may limit the measurement; the USB 2.0 port caps practical bulk throughput around ~280–320 Mbit/s anyway. CPU was ~78% idle, and moving USB IRQ 690 to big cores (`smp_affinity=f0`) changed nothing (212–218 Mbit/s). Tuning variants T1/T2/T3 gave at most ~4.6% gain from the phone (226 vs ~216 Mbit/s in T2/T3) and no gain to the phone; baseline was kept (see [TUNING_PLAN.md](TUNING_PLAN.md)).
- **Redmi Note 3:** ~90 Mbit/s down / ~74 Mbit/s up on Ethernet vs ~40 Mbit/s on 2.4 GHz Wi-Fi (laptop on 866.7 Mbit/s Wi-Fi link, phone 540% idle of 600%, 0 eth0 errors/drops). Phone-side bottleneck (likely legacy `msm_hsusb_host` / 3.10 kernel / power settings; not measured).

## Reproduce

1. On the phone (`iperf3` binary required): `iperf3 -s -p 5202 -B <phone-ip>`
2. On the PC: `iperf3 -c <phone-ip> -p 5202 -P 4 -t 8` (to phone) and `... -R` (from phone).
3. Do not run the `iperf3` server on a Windows PC unless allowed in Windows Firewall (timed out by default).
4. Use a wired PC adapter (gigabit) to measure the true USB 2.0 ceiling.

## Known limits

- Only two devices and one dongle model (`0bda:8153` RTL8153B) tested.
- Throughput is below gigabit because both phones have USB 2.0 ports.
- Redmi Note 3 `iperf3` speed test was run on the identical RAM-booted image only (cold boot and ~3 s dongle link-up were verified after the permanent flash, but `iperf3` was not re-run); audio/camera/GPS/modem on the rebuilt kernel are untested.
- Long-term stability (hours/days), suspend/resume, hot-replug after boot, charging with an OTG hub, and `scripts/ecm_bind.sh` are not tested.
- Module/kernel builds must match the exact kernel version and config; any kernel update needs a rebuild.
