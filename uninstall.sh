#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Module Uninstall Script
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

MODDIR=${0%/*}
[ -z "$MODDIR" ] && MODDIR=$(dirname "$0")

# Clean up module runtime flags, logs, and temporary files
rm -f "$MODDIR/.restore-port-packages" \
      "$MODDIR/floating_feature.log" \
      "$MODDIR/a0x-service.log" \
      "$MODDIR/a0x-boot-completed.log" \
      "$MODDIR"/*.tmp \
      "$MODDIR"/*.add \
      "$MODDIR"/.action-key* \
      "$MODDIR"/.uninstall-key* 2>/dev/null || true

rmdir "$MODDIR/.restore-running" 2>/dev/null || true
rmdir "$MODDIR/system/lib64" 2>/dev/null || true

exit 0
