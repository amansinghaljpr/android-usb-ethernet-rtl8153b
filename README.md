# Android USB Ethernet Driver (RTL8153B)

Make Realtek RTL8153 USB gigabit Ethernet dongles work on older Android phones whose kernel does not know the newer chip revisions.

**Status: works on the ASUS ZenFone Max Pro M2 (X01BD).** Other phones: help wanted (see the table below).

## The problem

Plug a Realtek `0bda:8153` "USB 10/100/1000 LAN" dongle into an old Android kernel (3.x / 4.4) and the built-in `r8152` driver (v1.08.3) says:

```
r8152 ...: Unknown version 0x6010
r8152 ...: Unknown Device
```

No `eth0` appears. Version `0x6010` is the RTL8153B chip. Mainline Linux supports it since v4.13, but the phone kernel never got that code.

## The fix

Load Realtek's own out-of-tree `r8152` driver (v2.22.1, GPL-2.0) as a separate kernel module named `r8152_rtk`. This repo holds the small patch, the build scripts and a Magisk module wrapper. It does not hold Realtek's source (see `NOTICE.md`).

## Quick start

You need a rooted phone with Magisk and a kernel that matches the shipped binary exactly (see the table).

Option A: use a release.
1. Download the Magisk module zip for your kernel from the Releases page.
2. In Magisk: Modules, Install from storage, pick the zip, reboot.
3. Plug in the dongle. `eth0` appears and Android uses it automatically.

Option B: build it yourself. See [docs/PORTING.md](docs/PORTING.md).

Quick manual test, without Magisk, as root: `insmod r8152_rtk.ko`, then plug in the dongle.

## How it works (6 lines)

1. The built-in `r8152` sees the dongle, does not know chip version 0x6010, and gives up with `-ENODEV`.
2. The kernel then tries other drivers that match the same USB ID.
3. `r8152_rtk` (Realtek v2.22.1, renamed) matches, knows the chip, and registers `eth0`.
4. It must be renamed: a second USB driver called `r8152` is refused with `-EBUSY`.
5. It must be built for your exact kernel (same source, same config), or the kernel refuses to load it.
6. Android's EthernetService then configures `eth0` by DHCP with no extra work.

Details: [docs/HOW-IT-WORKS.md](docs/HOW-IT-WORKS.md).

## Support matrix

| Phone | SoC | Kernel | Android | Dongle | Status |
|-------|-----|--------|---------|--------|--------|
| ASUS ZenFone Max Pro M2 (X01BD) | SDM660 | 4.4.261-perf+ | LineageOS 18.1 (Android 11) | `0bda:8153`, RTL8153B | Works |
| Others | | | | | Help wanted |

Measured speed on the X01BD: about 180-220 Mbit/s (the phone has USB 2.0). See [docs/RESULTS.md](docs/RESULTS.md).

## Safety

- Loading a kernel module can crash the phone. If that happens, one normal reboot recovers it, because nothing loads at boot until you install the Magisk module.
- A module built for a different kernel is refused by the kernel (`Exec format error`). Do not force it with `insmod -f`.
- If the Magisk module ever causes trouble, boot to TWRP (or any root shell) and create an empty file `/data/adb/modules/r8152_rtk/disable`. The module then does nothing on the next boot. Magisk safe mode (hold Volume-down during boot) also disables modules.
- You use this at your own risk. No warranty.

## Layout

- `driver/r8152_rtk.patch`: patch for Realtek r8152 v2.22.1 (rename plus two compatibility shims).
- `scripts/build_r8152_module.sh`: build the module against a prepared kernel tree.
- `scripts/extmod_prepare0.mk`: make workaround for arm64 external module builds on 4.4.
- `scripts/ecm_bind.sh`: untested alternative using CDC-ECM mode (see PORTING.md).
- `magisk/r8152_rtk/`: Magisk module files (`module.prop`, `service.sh`). `service.sh` waits for boot, then runs `insmod /data/adb/modules/r8152_rtk/r8152_rtk.ko`. Create a `disable` file in the module folder to turn it off.
- `configs/`: kernel config of the tested phone, as a reference.
- `docs/`: PORTING, RESULTS, HOW-IT-WORKS.

## License

GPL-2.0. See `LICENSE` and `NOTICE.md`.
