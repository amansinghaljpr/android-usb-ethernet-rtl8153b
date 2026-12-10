#!/system/bin/sh
# Load r8152_rtk after boot. To disable: create /data/adb/modules/r8152_rtk/disable
MODDIR=${0%/*}
LOG=/data/local/tmp/r8152_rtk.log
while [ "$(getprop sys.boot_completed)" != "1" ]; do sleep 2; done
if grep -q '^r8152_rtk ' /proc/modules; then
  echo "$(date) already loaded" >> $LOG
else
  insmod "$MODDIR/r8152_rtk.ko" >> $LOG 2>&1
  echo "$(date) insmod rc=$?" >> $LOG
fi
