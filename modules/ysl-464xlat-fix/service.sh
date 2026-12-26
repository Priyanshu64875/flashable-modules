#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/module.log"

log_msg() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG"
}

set_p() {
  if command -v resetprop >/dev/null 2>&1; then
    resetprop "$1" "$2" >/dev/null 2>&1 || resetprop -n "$1" "$2" >/dev/null 2>&1
  else
    setprop "$1" "$2" >/dev/null 2>&1
  fi
}

apply_xlat() {
  changed=0
  for p in persist.vendor.net.doxlat persist.net.doxlat net.464xlat.cellular.enabled; do
    val=$(getprop "$p")
    if [ "$val" != "true" ]; then
      set_p "$p" true
      changed=1
    fi
  done
  [ "$changed" = "1" ] && log_msg "Re-applied 464XLAT props (was overridden by vendor/RIL)"
}

apply_sysctl() {
  if [ -r /proc/sys/net/ipv4/tcp_available_congestion_control ]; then
    if grep -qw bbr /proc/sys/net/ipv4/tcp_available_congestion_control; then
      [ -w /proc/sys/net/core/default_qdisc ] && echo fq > /proc/sys/net/core/default_qdisc
      [ -w /proc/sys/net/ipv4/tcp_congestion_control ] && echo bbr > /proc/sys/net/ipv4/tcp_congestion_control
    fi
  fi

  [ -w /proc/sys/net/ipv4/tcp_mtu_probing ] && echo 1 > /proc/sys/net/ipv4/tcp_mtu_probing
  [ -w /proc/sys/net/ipv4/tcp_fastopen ] && echo 3 > /proc/sys/net/ipv4/tcp_fastopen
  [ -w /proc/sys/net/ipv4/tcp_slow_start_after_idle ] && echo 0 > /proc/sys/net/ipv4/tcp_slow_start_after_idle
  [ -w /proc/sys/net/ipv4/tcp_tw_reuse ] && echo 1 > /proc/sys/net/ipv4/tcp_tw_reuse
  [ -w /proc/sys/net/ipv4/tcp_sack ] && echo 1 > /proc/sys/net/ipv4/tcp_sack
  [ -w /proc/sys/net/ipv4/tcp_window_scaling ] && echo 1 > /proc/sys/net/ipv4/tcp_window_scaling
  [ -w /proc/sys/net/ipv4/tcp_timestamps ] && echo 1 > /proc/sys/net/ipv4/tcp_timestamps
}

while [ "$(getprop sys.boot_completed)" != "1" ]; do
  sleep 2
done

sleep 5

: > "$LOG"
log_msg "Module started"
apply_xlat
apply_sysctl
log_msg "Initial apply done (cc=$(cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null), qdisc=$(cat /proc/sys/net/core/default_qdisc 2>/dev/null))"

(
  while [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && [ -d "$MODDIR" ]; do
    sleep 20
    apply_xlat
  done
) &
