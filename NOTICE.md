# Notice

- `driver/r8152_rtk.patch` is a patch against the Realtek `r8152` out-of-tree Linux driver (v2.22.1), which is licensed GPL-2.0. The patch is a derived work and is released under GPL-2.0 too. Credit for the driver goes to Realtek Semiconductor Corp. ("Realtek nic sw"). The patent notice the driver prints at load time is Realtek's, not ours.
- The Linux kernel is GPL-2.0. Kernel modules built with this repo link against it and are GPL-2.0.
- This repository contains only the patch, scripts, a Magisk module wrapper, a reference kernel config and documentation. It does **not** contain Realtek's source code or any `.ko` file. Those are git-ignored. Fetch the Realtek source yourself (see `docs/PORTING.md`). Binary releases carry one prebuilt module per exact kernel build.
- Realtek, RTL8153, Android, Magisk, LineageOS and ASUS are trademarks of their owners. This project is not affiliated with any of them.
