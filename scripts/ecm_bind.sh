#!/system/bin/sh
# Stage 0: make a Realtek 0bda:8153 dongle run in CDC-ECM mode via the built-in cdc_ether driver.
# Run as root on the phone: nohup sh /data/local/tmp/ecm_bind.sh &
LOG=/data/local/tmp/eth.log
USB=/sys/bus/usb
log() { echo "$(date +%T) $*" >> $LOG; }
trap 'echo 1 > $USB/drivers_autoprobe' EXIT INT TERM
echo "0bda 8153 2 0 0" > $USB/drivers/cdc_ether/new_id 2>>$LOG
log "script start"
while true; do
  for d in $USB/devices/[0-9]*-[0-9]*; do
    case "$d" in *:*) continue;; esac
    [ "$(cat $d/idVendor 2>/dev/null)" = "0bda" ] || continue
    [ "$(cat $d/idProduct 2>/dev/null)" = "8153" ] || continue
    n=$(basename $d)
    [ -e $d/$n:2.0/driver ] && continue
    log "dongle $n config=$(cat $d/bConfigurationValue)"
    echo 0 > $USB/drivers_autoprobe
    echo 2 > $d/bConfigurationValue
    sleep 1
    echo "$n:2.0" > $USB/drivers/cdc_ether/bind 2>>$LOG
    log "bind rc=$?"
    echo 1 > $USB/drivers_autoprobe
    sleep 2
    log "net: $(ls /sys/class/net | tr '\n' ' ')"
  done
  sleep 2
done
