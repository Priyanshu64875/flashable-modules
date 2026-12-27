#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/module.log"
WAKELOCK="hotspot_tether_keepalive"
ACTIVE_IF=""
LOCK_HELD=0

log_msg() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG"
}

find_active_tether_iface() {
  for d in /sys/class/net/wlan[1-9] \
           /sys/class/net/softap[0-9]* \
           /sys/class/net/ap_br_wlan[0-9]* \
           /sys/class/net/ap_br_softap[0-9]* \
           /sys/class/net/rndis[0-9]* \
           /sys/class/net/ncm[0-9]* \
           /sys/class/net/usb[0-9]*; do
    [ -d "$d" ] || continue
    flags=$(cat "$d/flags" 2>/dev/null)
    case "$flags" in
      *[13579bdfBDF])
        echo "${d##*/}"
        return 0
        ;;
    esac
  done
  return 1
}

acquire_lock() {
  iface="$1"
  if [ "$LOCK_HELD" = "0" ]; then
    [ -w /sys/power/wake_lock ] && echo "$WAKELOCK" > /sys/power/wake_lock 2>/dev/null || true
    # Disable Wi-Fi AP power save if iw is available
    if command -v iw >/dev/null 2>&1; then
      case "$iface" in
        wlan*|softap*) iw dev "$iface" set power_save off >/dev/null 2>&1 || true ;;
      esac
    fi
    LOCK_HELD=1
    ACTIVE_IF="$iface"
    log_msg "Tether ON ($iface): wakelock acquired to prevent screen-off slowdown"
  fi
}

release_lock() {
  if [ "$LOCK_HELD" = "1" ]; then
    [ -w /sys/power/wake_unlock ] && echo "$WAKELOCK" > /sys/power/wake_unlock 2>/dev/null || true
    log_msg "Tether OFF ($ACTIVE_IF): wakelock released"
    LOCK_HELD=0
    ACTIVE_IF=""
  fi
}

cleanup() {
  release_lock
  exit 0
}
trap cleanup INT TERM

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done

# Ensure Wi-Fi never sleeps when screen turns off (policy 2 = NEVER)
settings put global wifi_sleep_policy 2 >/dev/null 2>&1 || true

: > "$LOG"
log_msg "Hotspot Screen-Off Speed Fix v1.0 started"

while [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && [ -d "$MODDIR" ]; do
  IFACE="$(find_active_tether_iface || true)"
  if [ -n "$IFACE" ]; then
    acquire_lock "$IFACE"
  else
    release_lock
  fi
  sleep 5
done

release_lock
