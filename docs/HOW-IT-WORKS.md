# How it works

Purpose: explains USB probing order, driver renaming, kernel matching, and the two supported integration routes.

## Probing order

When you plug in the dongle, the USB core offers it to every registered driver whose ID table matches `0bda:8153`.

1. The built-in `r8152` (v1.08.3) is tried. It reads the chip version register, gets `0x6010`, does not find it in its list (it knows only 0x4c00, 4c10, 5c00, 5c10, 5c20, 5c30), logs `Unknown version` and returns `-ENODEV`.
2. When a probe returns `-ENODEV`, the kernel tries the next matching driver. So a module loaded earlier with `insmod` gets its turn.
3. `r8152_rtk` is Realtek's v2.22.1. Its code handles `0x6010` (`RTL_VER_09`, the RTL8153B), so it creates `eth0`.
4. Android's EthernetService watches for `eth*` interfaces, runs DHCP and makes the link a network. No extra setup is needed.

The module must be loaded before the dongle is plugged in, or the dongle must be re-plugged afterwards. The Magisk module loads it at boot.

## Why rename

The USB core refuses to register two USB drivers with the same name. Realtek's driver calls itself `r8152`, and so does the built-in one, so `usb_register` fails with `-EBUSY`. The patch changes the module name and the driver name to `r8152_rtk`.

## Why you need the exact kernel

Kernel modules are checked against the running kernel when loaded:

- **vermagic**: the string stored in the module (kernel version, SMP, preempt, modversions, architecture) must match `uname -r` and the build flags.
- **MODVERSIONS**: every kernel function the module uses has a CRC of its prototype. The CRC depends on the kernel source and config. If any differs, you get `disagrees about version of symbol`.

So you build against the same source tree and the same `/proc/config.gz` of the phone. A full kernel build is run once only to produce `Module.symvers` (the CRC list). The module itself then builds in under a minute.

## Patch contents

- Rename (Makefile, `MODULENAME`).
- `netif_trans_update()` shim: the function appeared in kernel 4.7, the phone has 4.4.
- `in_compat_syscall()` shim: mapped to `is_compat_task()` on old kernels.

The build also needs `scripts/extmod_prepare0.mk`: on arm64 4.4 the VDSO prepare step depends on a `prepare0` target that does not exist for external (`M=`) builds, so the file defines an empty one.

## Route B: built-in kernel rebuild (no module support)

When `CONFIG_MODULES` is off (as on the Redmi Note 3 `3.10.108` kernel), Realtek v2.22.1 replaces `drivers/net/usb/r8152.c` and `compatibility.h` directly in the kernel build (no rename needed) with 3.10 shims (`driver/kenzo/`). With `cdc_ether` also built in on `kenzo`, the dongle briefly binds `cdc_ether` (config 2) before `r8152` resets the device to config 1 and registers `eth0`.

## Alternative: CDC-ECM

The dongle has a second USB configuration that speaks standard CDC-ECM, which the built-in `cdc_ether` driver can run. Two blockers: `cdc_ether` blacklists `0bda:8153` ECM, and the built-in `r8152` forces the dongle back to configuration 1. `scripts/ecm_bind.sh` tries to get around both, but it was **not tested**, because the module route worked first.
