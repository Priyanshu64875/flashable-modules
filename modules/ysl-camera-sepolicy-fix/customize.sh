SKIPUNZIP=0
set_perm_recursive "$MODPATH" 0 0 0755 0644
ui_print "- YSL Camera SELinux Fix installed"
ui_print "- Allows mm-qcamerad to read camera_prop safely"
