#!/system/bin/sh
MODDIR=${0%/*}
LOG="$MODDIR/module.log"
LAST_REFRESH=0

log_msg() {
  echo "$(date '+%Y-%m-%d %H:%M:%S') $1" >> "$LOG"
}

find_resetprop() {
  for p in "$(command -v resetprop 2>/dev/null)" \
    /data/adb/ksu/bin/resetprop \
    /data/adb/ap/bin/resetprop \
    /data/adb/magisk/resetprop; do
    if [ -n "$p" ] && [ -x "$p" ]; then
      echo "$p"
      return 0
    fi
  done
  return 1
}

RP="$(find_resetprop || true)"

set_p() {
  if [ -n "$RP" ]; then
    "$RP" "$1" "$2" >/dev/null 2>&1 || "$RP" -n "$1" "$2" >/dev/null 2>&1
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
  return $changed
}

has_cellular_v4() {
  ip -4 addr show 2>/dev/null | grep -qE "v4-rmnet|rmnet_data[0-9]+"
}

has_cellular_internet() {
  dumpsys connectivity 2>/dev/null | grep -qE "MOBILE\[.*CONNECTED.*Transports: CELLULAR.*INTERNET"
}

refresh_cellular_data() {
  now=$(date +%s)
  if [ $((now - LAST_REFRESH)) -lt 60 ]; then
    return 0
  fi

  if has_cellular_v4; then
    return 0
  fi

  if ! has_cellular_internet; then
    return 0
  fi

  LAST_REFRESH="$now"
  log_msg "Cellular IPv4 missing after boot/override; refreshing mobile data"
  svc data disable >/dev/null 2>&1 || true
  sleep 2
  svc data enable >/dev/null 2>&1 || true
  sleep 8

  if has_cellular_v4; then
    v4_if=$(ip -4 addr show 2>/dev/null | grep -E "v4-rmnet|rmnet_data[0-9]+" | head -n1)
    log_msg "Cellular IPv4 is UP: $v4_if"
  else
    # Skip airplane-mode fallback if a voice call is active
    in_call=$(dumpsys telephony.registry 2>/dev/null | grep -m1 "mCallState=" | tr -cd '0-9')
    if [ -n "$in_call" ] && [ "$in_call" != "0" ]; then
      log_msg "Skipped airplane fallback (active call state=$in_call)"
      return 0
    fi
    log_msg "Cellular IPv4 still missing after svc data refresh (trying airplane cycle)"
    cmd connectivity airplane-mode enable >/dev/null 2>&1 || true
    sleep 3
    cmd connectivity airplane-mode disable >/dev/null 2>&1 || true
    sleep 10
    if has_cellular_v4; then
      v4_if=$(ip -4 addr show 2>/dev/null | grep -E "v4-rmnet|rmnet_data[0-9]+" | head -n1)
      log_msg "Cellular IPv4 is UP after fallback: $v4_if"
    else
      log_msg "WARN: Cellular IPv4 still missing after fallback"
    fi
  fi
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
  sleep 1
done

: > "$LOG"
log_msg "Module v1.1 started (resetprop=${RP:-setprop})"

# Apply immediately upon boot completion
apply_xlat || true
apply_sysctl
log_msg "Initial apply done (cc=$(cat /proc/sys/net/ipv4/tcp_congestion_control 2>/dev/null), qdisc=$(cat /proc/sys/net/core/default_qdisc 2>/dev/null))"

# Give RIL/data a moment to come up, re-assert props, and refresh if IPv4 is missing
sleep 6
apply_xlat || true
refresh_cellular_data

# Lightweight guard: only re-applies/refreshes if vendor RIL flips 464XLAT off later
(
  while [ ! -f "$MODDIR/disable" ] && [ ! -f "$MODDIR/remove" ] && [ -d "$MODDIR" ]; do
    sleep 20
    if ! apply_xlat; then
      # apply_xlat returns 1 when it had to re-apply a flipped property
      refresh_cellular_data
    fi
  done
) &
