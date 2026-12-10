# android-usb-ethernet

Make Realtek RTL8153-family USB gigabit LAN dongles work on Android phones whose old kernels (3.x / 4.4) do not know the newer chip revisions.

Status: planning. First target: ASUS ZenFone Max Pro M2 (X01BD, SDM660, kernel 4.4.261), dongle `0bda:8153`, hw version `0x6010`
(kernel log: `r8152 ...: Unknown version 0x6010`).

Goal: a driver fix packaged as a loadable module plus a per-phone recipe, so it can be reused on other older phones.

License: GPL-2.0 (kernel driver code).
