SKIPUNZIP=0
set_perm_recursive "$MODPATH" 0 0 0755 0644
set_perm "$MODPATH/service.sh" 0 0 0755
ui_print "- Hotspot Screen-Off Speed Fix installed"
ui_print "- Automatically activates only while hotspot/USB tether is ON"
