SKIPUNZIP=0
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/post-fs-data.sh" 0 0 0755
set_perm "$MODPATH/service.sh" 0 0 0755
ui_print "- YSL 464XLAT & IPv4 Speed Fix installed"
ui_print "- Reboot, turn off VPN, and verify v4-rmnet_data4"
