# Results

All tests on one device, 2026-12-10.

## Hardware and software

| Item | Value |
|------|-------|
| Phone | ASUS ZenFone Max Pro M2 (X01BD), SDM660 |
| ROM | LineageOS 18.1 (Android 11), Magisk root |
| Kernel | 4.4.261-perf+ |
| Phone USB port | USB 2.0 (480 Mbit/s) |
| Dongle | Realtek `0bda:8153` "USB 10/100/1000 LAN", hw version 0x6010 (RTL8153B) |
| Driver | Realtek r8152 v2.22.1 as `r8152_rtk` |

## What works

- `insmod r8152_rtk.ko` makes `eth0` appear.
- Link is 1000 Mbit/s with the router.
- DHCP works, Android's EthernetService uses `eth0` by itself, internet works.
- Magisk module loads it after boot.

## Throughput (iperf3)

| Direction | Mbit/s |
|-----------|--------|
| Laptop to phone | about 180-212 |
| Phone to laptop | about 220 |

The laptop was on Wi-Fi, so it may have limited these numbers. The USB 2.0 port caps real throughput at roughly 300 Mbit/s anyway.

CPU was about 78% idle during the test. Moving the USB interrupt to a big core changed nothing. So the CPU is not the limit.

## Reproduce

1. On the phone (root shell, with iperf3 installed): `iperf3 -s`
2. On the PC: `iperf3 -c <phone-ip>` (to the phone) and `iperf3 -c <phone-ip> -R` (from the phone).
3. Do not run the server on a Windows PC unless you allow iperf3 in the firewall: it was blocked by default. Using the phone as server avoids this.
4. Use a wired PC for a fair number.

## Known limits

- Only one device and one dongle model tested.
- Throughput is below gigabit because of USB 2.0.
- Long-term stability (days) not measured.
- The CDC-ECM route was not tested.
- The module must match the kernel build exactly; any kernel update needs a rebuild.
