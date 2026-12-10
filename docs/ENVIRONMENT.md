# Environment

Purpose: the full system configurations used on 2026-12-10 (ZenFone Max Pro M2) and 2026-12-11 (Redmi Note 3), quoted from the raw dumps.

Times are IST (+05:30). The raw dumps are private and git-ignored; values are quoted here with identifiers removed (phone USB serials, dongle serial and MAC, build host name, Wi-Fi names).

## 1. Phone 1: ASUS ZenFone Max Pro M2 (X01BD)

| Item | Value | Source |
|------|-------|--------|
| Model | `ro.product.model=ASUS_X01BDA` (ASUS ZenFone Max Pro M2) | phone dump |
| Device | `ro.product.device=ASUS_X01BD_1` | phone dump |
| Board / platform | `ro.product.board=sdm660`, `ro.board.platform=sdm660`, `ro.hardware=qcom` | phone dump |
| SoC | `Hardware : Qualcomm Technologies, Inc SDM660` (8 cores: `top` showed 800%cpu) | phone dump, `top` |
| ABI | `ro.product.cpu.abi=arm64-v8a` | phone dump |
| RAM | `MemTotal: 3825440 kB`, `SwapTotal: 2097148 kB` | phone dump |
| ROM | `ro.build.display.id=lineage_X01BD-userdebug 11 RQ3A.211001.001 56e263c642` (LineageOS 18.1) | phone dump |
| Android | release 11, SDK 30, security patch 2022-07-05 | phone dump |
| ROM build date | `Mon Jul 18 01:45:29 UTC 2022` | phone dump |
| Fingerprint | `asus/WW_X01BD/ASUS_X01BD_1:10/QKQ1/17.2018.2012.434-20201203:user/release-keys` | phone dump |
| Kernel | `Linux localhost 4.4.261-perf+ #1 SMP PREEMPT Mon Jul 18 02:14:23 UTC 2022 aarch64` | phone dump |
| Kernel compiler | `Android (6877366 based on r383902b1) clang version 11.0.2` | `/proc/version` |
| Magisk | `30.7:MAGISK:R`, version code 30700 | phone dump |
| SELinux | `Enforcing` | phone dump |
| Bootloader | `ro.boot.verifiedbootstate=orange`, `ro.boot.flash.locked=0` (unlocked) | phone dump |
| Slot | `ro.boot.slot_suffix=` (empty, not an A/B device) | phone dump |
| Phone Wi-Fi address | `wlan0` had 192.168.1.3/24 (wireless adb on port 5555) | session facts |
| Phone boot | last boot about 22:25:55 (derived from the reboot test) | session facts |

### Kernel config (selected, from `/proc/config.gz`; full copy in `configs/x01bd_phone.config`)

The saved config has 5022 lines and `CONFIG_MODVERSIONS=y` appears once.

```
CONFIG_SMP=y
CONFIG_LOCALVERSION="-perf"
CONFIG_MODULES=y
# CONFIG_MODULE_FORCE_LOAD is not set
CONFIG_MODULE_UNLOAD=y
CONFIG_MODVERSIONS=y
# CONFIG_MODULE_SIG is not set
CONFIG_PREEMPT=y
CONFIG_COMPAT_VDSO=y
# CONFIG_MAC80211 is not set
CONFIG_ETHERNET=y
CONFIG_USB_RTL8150=y
CONFIG_USB_RTL8152=y
CONFIG_USB_USBNET=y
CONFIG_USB_NET_AX8817X=y
CONFIG_USB_NET_AX88179_178A=y
CONFIG_USB_NET_CDCETHER=y
CONFIG_USB_NET_CDC_NCM=y
# CONFIG_USB_NET_DM9601 is not set
# CONFIG_USB_NET_SMSC75XX is not set
# CONFIG_USB_NET_SMSC95XX is not set
# CONFIG_USB_NET_RNDIS_HOST is not set
# CONFIG_USB_OTG is not set
CONFIG_USB_XHCI_HCD=y
CONFIG_USB_DWC3=y
```

What matters:

| Option | Value | Why it matters |
|--------|-------|----------------|
| `CONFIG_MODULES` | y | modules can be loaded at all |
| `CONFIG_MODULE_SIG` | not set | unsigned module is accepted |
| `CONFIG_MODVERSIONS` | y | module must be built with matching symbol CRCs |
| `CONFIG_MODULE_FORCE_LOAD` | not set | `insmod -f` is not available |
| `CONFIG_USB_RTL8152` | y | old built-in r8152 (v1.08.3), which fails on 0x6010 |
| `CONFIG_COMPAT_VDSO` | y | arm32 gcc is needed for the build |
| `CONFIG_USB_OTG` | not set | (recorded only; no effect was observed) |

### Phone USB

| Item | Value |
|------|-------|
| Controller | `xhci-hcd xhci-hcd.0.auto`, `hci version 0x110`, `irq 690, io mem 0x0a800000` |
| IRQ line | GICv3 163 "dwc3, xhci-hcd:usb1", Linux IRQ number 690 |
| Port speed | `new high-speed USB device number 2`, sysfs speed file = `480` (USB 2.0) |
| Port type | micro-USB, only one port (per the owner/plan; the dongle occupied it) |

### Phone CPU (during iperf3)

- Governor `interactive`.
- cpu0-3 at 1843200 kHz, cpu4-7 at 1113600 kHz.

### Built-in driver strings (dmesg)

- `usbcore: registered new interface driver r8152` at uptime 0.458930 s (the built-in v1.08.3).

## 2. Dongle

| Item | Value |
|------|-------|
| Vendor:product | `0bda:8153` (`idVendor=0bda, idProduct=8153`) |
| Manufacturer string | `Realtek` |
| Product string | `USB 10/100/1000 LAN` |
| Chip | RTL8153B (hardware version register 0x6010 = `RTL_VER_09`) |
| dumpsys version | `31.1513` |
| Class | device class 0, subclass 0, protocol 0 |
| Configurations | 2 |
| Config 1 | vendor class 255/255, protocol 0; attributes 160 (0xA0 by arithmetic); `max_power=140`; 3 endpoints: bulk in and bulk out, 512 bytes, plus interrupt in |
| Config 2 | CDC interfaces: `1-1:2.0` class 02/06 (CDC-ECM) and `1-1:2.1` class 0a/00 |
| Power | sysfs shows `140mA` |
| Serial and MAC | exist, deliberately not recorded here |
| Negotiated link | 1000 Mbit/s full duplex, MTU 1500 (from sysfs) |

The sysfs dump line order was `0bda 8153 480 31fd 140mA 2 1 Realtek ...`. The dump has no labels. The fields are read as vendor, product, speed, (unlabeled `31fd`), MaxPower, (unlabeled `2`), (unlabeled `1`). Treat the unlabeled ones as probable: `2` = number of configurations, `1` = active configuration.

## 3. Network

| Item | Value |
|------|-------|
| Router / gateway | 192.168.1.1 |
| Subnet | 192.168.1.0/24 |
| Phone eth0 lease | 192.168.1.108/24, brd 192.168.1.255 (DHCP) |
| eth0 | `eth0: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc pfifo_fast state UP`, interface index 32 |
| Link | speed 1000, duplex full, MTU 1500 |
| Laptop | on Wi-Fi, 192.168.1.8; its Ethernet adapter was disconnected |
| Phone Wi-Fi | stayed connected the whole time (192.168.1.3) |
| ethtool | `ethtool: inaccessible or not found` on the phone |
| Android Ethernet | `EthernetTracker`, filter `eth\d`, default interface `eth0` |
| Route | `ip route get 8.8.8.8` = via 192.168.1.1 dev eth0 table eth0 src 192.168.1.108 |

## 4. PC (build host and test host)

| Item | Value |
|------|-------|
| OS | `Microsoft Windows 11 Pro`, `10.0.26200 N/A Build 26200` (`Microsoft Windows [Version 10.0.26200.9974]`) |
| Host role | Laptop (build host and iperf3 test host) |
| RAM | `Total Physical Memory: 31,971 MB` |
| Disk note | C: was 93% full (about 35 GB free, per the plan), so the build went to E: |
| WSL distro | `Ubuntu 22.04.5 LTS`, installed to `E:\WSL\Ubuntu2204` with `wsl --install -d Ubuntu-22.04 --location E:\WSL\Ubuntu2204 --no-launch` |
| WSL kernel | `6.18.33.2-microsoft-standard-WSL2` |
| WSL resources | 16 cores; `Mem: 15Gi` total; disk 1007G with 954G free; WSL 2.7.11 (per the plan, not re-measured) |
| Python | 3.10.12 (plus symlink `/usr/bin/python` -> `python3`, see BUGS_AND_FIXES B7) |
| gcc (host) | `gcc (Ubuntu 11.4.0-1ubuntu1~22.04.3) 11.4.0` |
| make | GNU Make 4.3 |
| bison | GNU Bison 3.8.2 |
| Packages installed | build-essential bc bison flex libssl-dev libelf-dev git curl python3 cpio kmod lz4 xz-utils zlib1g-dev device-tree-compiler |
| Docker Desktop | not running, not used |

### Toolchain and sources (in the WSL home, directory `~/k`)

| Component | Version / commit |
|-----------|------------------|
| clang | `Android (6877366 based on r383902b1) clang version 11.0.2 (https://android.googlesource.com/toolchain/llvm-project b397f81060ce6d701042b782172ed13bee898b79)`, `Target: x86_64-unknown-linux-gnu` (same string as the phone kernel's compiler) |
| gcc64 (aarch64 4.9, LineageOS) | commit `be79a1c` |
| gcc32 (arm 4.9, LineageOS) | commit `da10d2b` |
| Kernel source | LineageOS `android_kernel_asus_sdm660`, branch `lineage-18.1`, commit `e26f265140972b3fc24b583790d7910d907eb580`, dated `Sun Aug 1 21:06:15 2021 +0530`; defconfig `X01BD_defconfig` (replaced by the phone's own config) |
| Driver source | Realtek r8152 v2.22.1 (2026/06/03), from the `wget/realtek-r8152-linux` mirror, commit `328eb0984b45ab5ac51c2743ca0db2bdb949731b`, dated `Wed Oct 21 14:00:08 2026 +0200` (date as printed by git) |

### Build outputs

| File | Size | Notes |
|------|------|-------|
| `kernel.release` | `4.4.261-perf+` | exact match to the phone |
| `Module.symvers` | 555665 bytes | 2026-12-10 23:09 |
| `arch/arm64/boot/Image.gz-dtb` | 12751696 bytes | 2026-12-10 23:09; built but never flashed or booted |
| `build.log` | 3803 lines | 0 lines with `warning:`, 4 lines matching "error" (not inspected) |
| `r8152_rtk.ko` | 4868576 bytes on disk | vermagic `4.4.261-perf+ SMP preempt mod_unload modversions aarch64`, `depends:` empty |
| `r8152_rtk` in `/proc/modules` | 300644 bytes | loaded size |

Module info lines seen on the phone: `author: Realtek nic sw <nic_swsd@realtek.com>`, `description: Realtek RTL8152/RTL8153 Based USB Ethernet Adapters`, `license: GPL`, aliases `usb:v0BDAp8050...`, `v0BDAp8053...` (and `v0BDAp8153`, as checked at build time).

## 5. Tool versions

| Tool | Version |
|------|---------|
| iperf3 on PC | `iperf 3.21 (cJSON 1.7.15)` |
| iperf3 on phone | `/system/bin/iperf3`; version not recorded |
| adb | `Android Debug Bridge version 1.0.41` |
| Shell on PC for adb | Git Bash (MSYS path conversion applies, see B5) and PowerShell |
| git | local repo, branch `main` |

## 6. Magisk module on the phone

Path `/data/adb/modules/r8152_rtk`, files owned root:root, label `u:object_r:system_file:s0`:

| File | Mode | Size |
|------|------|------|
| `module.prop` | 644 | 278 |
| `r8152_rtk.ko` | 644 | 4868576 |
| `service.sh` | 755 | 393 |

`module.prop` values: `id=r8152_rtk`, `name=RTL8153B USB Ethernet driver (r8152_rtk)`, `version=v2.22.1-x01bd`, `versionCode=1`, `author=android-usb-ethernet contributors`.

Related: [PROJECT_REPORT.md](PROJECT_REPORT.md), [TEST_LOG.md](TEST_LOG.md), [INDEX.md](INDEX.md).

## 7. Phone 2: Xiaomi Redmi Note 3 (`kenzo`, 2026-12-11)

| Item | Value | Source |
|------|-------|--------|
| Model / codename | Xiaomi Redmi Note 3 (`kenzo`) | kenzo facts |
| Platform / tree | `ro.board.platform=msm8952`; kernel tree `msm8956` (Snapdragon 650/652 class) | kenzo facts |
| RAM | 3 GB class (`MemTotal: 1888596 kB` seen in `top`, 1 GB swap `1048572 kB`) | kenzo facts |
| ROM | LineageOS 18.1 unofficial (Android 11, build 2021-08-07, `userdebug`, `test-keys`) | kenzo facts |
| Stock kernel | `3.10.108-Escrima-X28-Kamui-LightningBlade-PurpleLightning` (`#1 SMP PREEMPT Wed Aug 25 11:40:36 IST 2021`, Linaro GCC 6.4.1 2017.11) | kenzo facts |
| Root / modules | No root (`su` missing, `uid=2000` shell); `/proc/modules` missing (`CONFIG_MODULES` off); no USB Ethernet drivers | kenzo facts |
| Bootloader | `Device unlocked: true`, `Device critical unlocked: true`, `secure: yes`, `variant: MTP eMMC` | `fastboot oem device-info` |
| USB host | `msm_hsusb_host` (legacy Qualcomm, 480 Mbit/s high-speed), micro-USB port | kenzo facts |
| Network (before/after) | Wi-Fi `192.168.1.6` (2.4 GHz 802.11n, ch 1, 72 Mbit/s link); `eth0` `192.168.1.108/24` (DHCP, 1000 Mbit/s link) | kenzo facts |

### Kernel source, toolchain, and outputs (`kenzo`)

| Component | Details |
|-----------|---------|
| Kernel source | `AmolAmrit/Escrima_kernel_xiaomi_msm8956`, branch `pie-jackfix`, commit `3428df76160d` (2020-02-25) |
| Config base | Phone's `/proc/config.gz` + `driver/kenzo/kenzo_usbnet.config` (`CONFIG_MODULES=y`, `USB_USBNET=y`, `USB_NET_CDCETHER=y`, `USB_NET_CDC_NCM=y`, `USB_NET_AX8817X=y`, `USB_NET_AX88179_178A=y`, `USB_RTL8152=y`, `MODVERSIONS` off) |
| Toolchain | LineageOS GCC 4.9 (`aarch64` + `arm`), host GCC 11.4, `HOSTCFLAGS=-fcommon`, Makefile `CC = $(REAL_CC)` |
| Patched kernel (`Image.gz-dtb`) | 9,894,075 B (`Image.gz` 9,634,448 B + appended DTB 259,627 B); `uname -v` `#2 SMP PREEMPT Fri Dec 11 00:41:54 IST 2026` |
| Recovery (RAM-booted only) | Official TWRP `3.7.0_9-0-kenzo` (20,658,176 B, SHA-256 `530387c1...`) |
| Repacked boot image | `boot_kenzo_usbeth.img`, 67,108,864 B (64 MiB), SHA-256 `8f7f37e8...` (stock ramdisk 823,771 B, stock DTB, stock cmdline) |
