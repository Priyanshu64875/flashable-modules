#!/system/bin/sh
# Use -n during post-fs-data so init is never blocked before boot completes
if command -v resetprop >/dev/null 2>&1; then
  resetprop -n persist.vendor.net.doxlat true >/dev/null 2>&1
  resetprop -n persist.net.doxlat true >/dev/null 2>&1
  resetprop -n net.464xlat.cellular.enabled true >/dev/null 2>&1
fi
