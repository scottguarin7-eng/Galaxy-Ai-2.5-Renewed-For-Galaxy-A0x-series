#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Installer Script
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

[ -d "$MODPATH/system" ] || abort "! Module payload is incomplete"

# Safety guard: Remove incompatible A15/flagship runtime libs that trigger bootloops on A0x
rm -f "$MODPATH/system/lib64/libandroid_runtime.so" \
      "$MODPATH/system/lib64/libgui.so" 2>/dev/null || true
rmdir "$MODPATH/system/lib64" 2>/dev/null || true

# Refresh timestamps on APKs inside module payload
find "$MODPATH/system" -type f -name '*.apk' -exec touch {} \; 2>/dev/null || true

label_tree() {
  SOURCE=$1
  REFERENCE=$2
  [ -d "$SOURCE" ] || return 0
  [ -e "$REFERENCE" ] || return 0
  find "$SOURCE" -print | while IFS= read -r ENTRY; do
    RELATIVE=${ENTRY#"$SOURCE"}
    LABEL_FROM=$REFERENCE$RELATIVE
    while [ ! -e "$LABEL_FROM" ] && [ "$LABEL_FROM" != / ]; do
      LABEL_FROM=${LABEL_FROM%/*}
      [ -n "$LABEL_FROM" ] || LABEL_FROM=/
    done
    chcon --reference="$LABEL_FROM" "$ENTRY" 2>/dev/null || true
  done
}

ui_print "- Applying Galaxy AI A0x feature configuration..."
if [ -f "$MODPATH/gen-floating-feature.sh" ] && sh "$MODPATH/gen-floating-feature.sh" "$MODPATH"; then
  ui_print "- Feature configuration generated successfully."
else
  ui_print "! Warning: floating_feature generation had an issue. Check floating_feature.log."
fi

set_perm_recursive "$MODPATH/system" 0 0 0755 0644

if [ -f "$MODPATH/system/lib64/libC2paDps.camera.samsung.so" ]; then
  set_perm "$MODPATH/system/lib64/libC2paDps.camera.samsung.so" 0 0 0644 u:object_r:system_lib_file:s0
fi

label_tree "$MODPATH/system" /system
label_tree "$MODPATH/system/vendor" /vendor

touch "$MODPATH/.restore-port-packages"
ui_print "- Galaxy AI Renewed (A0x Edition) ready. Perform a full reboot."
