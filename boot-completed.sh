#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Boot Completed Verification & Safe Enabler
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

MODDIR=${0%/*}
[ -z "$MODDIR" ] && MODDIR=$(dirname "$0")

[ -f "$MODDIR/disable" ] && exit 0
[ -f "$MODDIR/remove" ] && exit 0

LOGFILE="$MODDIR/a0x-boot-completed.log"
log_msg() {
  echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" >> "$LOGFILE"
}

: > "$LOGFILE"
log_msg "boot-completed.sh started."

# Ensure incompatible A15/flagship runtime libs stay removed on A0x
for bad_lib in \
  "$MODDIR/system/lib64/libandroid_runtime.so" \
  "$MODDIR/system/lib64/libgui.so"; do
  if [ -f "$bad_lib" ]; then
    rm -f "$bad_lib"
    log_msg "Removed incompatible library: ${bad_lib##*/}"
  fi
done
rmdir "$MODDIR/system/lib64" 2>/dev/null || true

USER_ID=$(am get-current-user 2>/dev/null)
case "$USER_ID" in
  ''|*[!0-9]*) USER_ID=0 ;;
esac

# Keep stock Wallpaper & Style (dressroom) enabled to avoid wallpaper picker issues
pm enable --user "$USER_ID" com.samsung.android.app.dressroom >/dev/null 2>&1 || true
log_msg "Verified stock wallpaper picker state for user $USER_ID."

# Check if patched floating_feature.xml is visible in live /system/etc
if grep -q "MULTISOURCE_SEPARATOR" /system/etc/floating_feature.xml 2>/dev/null; then
  log_msg "Live /system/etc/floating_feature.xml has AI feature flags active."
else
  log_msg "Live /system/etc/floating_feature.xml still shows stock flags (NoMount / unmounted)."
fi

log_msg "boot-completed.sh finished cleanly."
exit 0
