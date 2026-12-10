#!/usr/bin/env python3
"""Apply the 3.10 compatibility edits to the Realtek r8152 v2.22.1 sources (idempotent).
Usage: apply_3_10_shims.py <dir containing r8152.c and compatibility.h>
Edits (verified in the kenzo build, 3.10.108-Escrima-X28):
  1. compatibility.h: netif_trans_update() and in_compat_syscall() shims for < 4.7
  2. compatibility.h: dev_consume_skb_any, skb_queue_len_lockless (< 4.7), strscpy (< 3.14)
  3. r8152.c: wrap the ACPI-only Dell/Lenovo MAC passthrough in #ifdef CONFIG_ACPI (arm64 3.10 has no ACPI types)
"""
import sys, os

d = sys.argv[1]
rc = os.path.join(d, "r8152.c")
ch = os.path.join(d, "compatibility.h")
MARK_END = "#endif /* LINUX_COMPATIBILITY_H */"

s = open(ch, encoding="utf-8", errors="replace").read()
if "kenzo 3.10 backport shims" not in s:
    shim = '''
/* kenzo 3.10 backport shims (added for 3.10.108-Escrima build) */
#if LINUX_VERSION_CODE < KERNEL_VERSION(4,7,0)
#include <linux/netdevice.h>
#include <linux/compat.h>
#ifndef netif_trans_update
static inline void netif_trans_update(struct net_device *dev)
{
	struct netdev_queue *txq = netdev_get_tx_queue(dev, 0);

	if (txq->trans_start != jiffies)
		txq->trans_start = jiffies;
}
#endif
#ifndef in_compat_syscall
#define in_compat_syscall()	is_compat_task()
#endif
#endif
'''
    block = '''
/* kenzo 3.10 backport shims: helpers newer than 3.10 used by the vendor driver */
#if LINUX_VERSION_CODE < KERNEL_VERSION(4,7,0)
#ifndef dev_consume_skb_any
#define dev_consume_skb_any(skb)	dev_kfree_skb_any(skb)
#endif
#ifndef skb_queue_len_lockless
#define skb_queue_len_lockless(list)	skb_queue_len(list)
#endif
#endif
#if LINUX_VERSION_CODE < KERNEL_VERSION(3,14,0)
#ifndef strscpy
#define strscpy(dst, src, n)		strlcpy((dst), (src), (n))
#endif
#endif
'''
    assert s.count(MARK_END) == 1
    s = s.replace(MARK_END, shim + block + "\n" + MARK_END)
    open(ch, "w", encoding="utf-8").write(s)
    print("compatibility.h: shims added")

s = open(rc, encoding="utf-8", errors="surrogateescape").read()
if "#ifdef CONFIG_ACPI\nstatic int rtl_mapt_read(" not in s:
    a = "static int rtl_mapt_read(struct r8152 *tp, char *mac_obj_name,"
    b = "\treturn ret;\n}\n\nstatic int rtl_hw_ether_addr("
    assert s.count(a) == 1 and s.count(b) == 1, (s.count(a), s.count(b))
    s = s.replace(a, "#ifdef CONFIG_ACPI\n" + a)
    stub = ("\treturn ret;\n}\n#else\n"
            "static int vendor_mac_passthru_addr_read(struct r8152 *tp,\n"
            "\t\t\t\t\t struct sockaddr_storage *ss)\n{\n\treturn -EOPNOTSUPP;\n}\n"
            "#endif /* CONFIG_ACPI (kenzo: arm64 3.10 build has no ACPI) */\n\n"
            "static int rtl_hw_ether_addr(")
    s = s.replace(b, stub)
    open(rc, "w", encoding="utf-8", errors="surrogateescape").write(s)
    print("r8152.c: ACPI guard added")
