#!/system/bin/sh
RP="$(command -v resetprop 2>/dev/null)"
[ -z "$RP" ] && [ -x /data/adb/ksu/bin/resetprop ] && RP=/data/adb/ksu/bin/resetprop
[ -z "$RP" ] && [ -x /data/adb/ap/bin/resetprop ] && RP=/data/adb/ap/bin/resetprop
[ -z "$RP" ] && [ -x /data/adb/magisk/resetprop ] && RP=/data/adb/magisk/resetprop

if [ -n "$RP" ]; then
  # Use -n during post-fs-data so init is never blocked before boot completes
  "$RP" -n persist.vendor.net.doxlat true >/dev/null 2>&1
  "$RP" -n persist.net.doxlat true >/dev/null 2>&1
  "$RP" -n net.464xlat.cellular.enabled true >/dev/null 2>&1
fi
