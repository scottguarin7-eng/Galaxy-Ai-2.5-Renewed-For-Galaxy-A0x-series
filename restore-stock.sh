#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Stock Restore & Cleanup Script
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

MODDIR=${0%/*}
[ -z "$MODDIR" ] && MODDIR=$(dirname "$0")

PLAN="$MODDIR/cleanup-packages.list"
CACHE_PLAN="$MODDIR/cleanup-cache.list"

if [ "${1:-}" != "--confirmed" ]; then
  echo "Use the module Action button and confirm with Volume Down."
  exit 1
fi

if [ "$(id -u)" != "0" ]; then
  echo "Root is needed now. Run the Action before removing KernelSU."
  exit 1
fi

if [ "$(getprop sys.boot_completed)" != "1" ] || ! pm list users >/dev/null 2>&1; then
  echo "Wait for Android to finish booting, then use the Action again."
  exit 1
fi

[ -r "$PLAN" ] || { echo "Missing cleanup package list."; exit 1; }
[ -r "$CACHE_PLAN" ] || { echo "Missing parser cache list."; exit 1; }

LOCKDIR="$MODDIR/.restore-running"
if ! mkdir "$LOCKDIR" 2>/dev/null; then
  echo "Stock restore is already running."
  exit 1
fi

cleanup_lock() {
  rmdir "$LOCKDIR" 2>/dev/null || true
}
trap cleanup_lock EXIT
trap 'exit 130' INT TERM

USERS=$(pm list users 2>/dev/null | sed -n 's/.*UserInfo{\([0-9][0-9]*\):.*/\1/p')
[ -n "$USERS" ] || { echo "Cannot determine Android user IDs."; exit 1; }

installed_for_user() {
  pm list packages --user "$1" "$2" 2>/dev/null | grep -Fxq "package:$2"
}

is_protected_wallpaper_pkg() {
  case "$1" in
    *dressroom*|*wallpaper.live*|*wallpaper.res*) return 0 ;;
    *) return 1 ;;
  esac
}

FAILED=0

while IFS= read -r LINE || [ -n "$LINE" ]; do
  LINE=$(printf '%s' "$LINE" | tr -d '\r')
  LINE=${LINE#"${LINE%%[![:space:]]*}"}
  case "$LINE" in
    ''|'#'*) continue ;;
  esac

  MODE=$(printf '%s' "$LINE" | awk '{print $1}')
  PACKAGE=$(printf '%s' "$LINE" | awk '{print $2}')

  case "$MODE" in
    stock|port) ;;
    *) continue ;;
  esac
  [ -n "$PACKAGE" ] || continue

  if is_protected_wallpaper_pkg "$PACKAGE"; then
    echo "Skipping protected wallpaper package: $PACKAGE"
    continue
  fi

  echo "Restoring $PACKAGE ($MODE)..."

  for USER_ID in $USERS; do
    installed_for_user "$USER_ID" "$PACKAGE" || continue
    am force-stop --user "$USER_ID" "$PACKAGE" >/dev/null 2>&1 || true
  done

  if [ "$MODE" = "stock" ]; then
    PATHS=$(pm path "$PACKAGE" 2>/dev/null)
    case "$PATHS" in
      *package:/data/app/*)
        if ! pm uninstall-system-updates "$PACKAGE" >/dev/null 2>&1; then
          FAILED=1
          continue
        fi
        ;;
    esac
  fi

  for USER_ID in $USERS; do
    installed_for_user "$USER_ID" "$PACKAGE" || continue
    if [ "$MODE" = "stock" ]; then
      RESULT=$(pm clear --user "$USER_ID" "$PACKAGE" 2>&1)
    else
      RESULT=$(pm uninstall --user "$USER_ID" "$PACKAGE" 2>&1)
    fi
    echo "$RESULT"
    case "$RESULT" in
      *Success*) ;;
      *) FAILED=1 ;;
    esac
    am force-stop --user "$USER_ID" "$PACKAGE" >/dev/null 2>&1 || true
  done
done < "$PLAN"

echo "Removing cached donor APK metadata..."
while IFS= read -r APK_DIR || [ -n "$APK_DIR" ]; do
  APK_DIR=$(printf '%s' "$APK_DIR" | tr -d '\r')
  APK_DIR=${APK_DIR#"${APK_DIR%%[![:space:]]*}"}
  case "$APK_DIR" in
    ''|'#'*) continue ;;
  esac

  for CACHE_DIR in /data/system/package_cache/*; do
    [ -d "$CACHE_DIR" ] || continue
    for CACHE_FILE in "$CACHE_DIR/$APK_DIR"-*; do
      [ -f "$CACHE_FILE" ] || continue
      echo "Removing parser cache: ${CACHE_FILE##*/}"
      rm -f "$CACHE_FILE" || FAILED=1
    done
  done
done < "$CACHE_PLAN"

if [ "$FAILED" -ne 0 ]; then
  echo "Some cleanup failed. Keep KernelSU, fix the error above, then retry."
  exit 1
fi

am force-stop com.sec.android.app.camera >/dev/null 2>&1 || true

if [ -f "$MODDIR/uninstall.sh" ]; then
  sh "$MODDIR/uninstall.sh" || exit 1
fi

touch "$MODDIR/disable" "$MODDIR/remove" || exit 1
echo
echo "Stock restore prepared. This module is marked for removal."
echo "You can now remove KernelSU and reboot."
echo "No root script is needed after reboot."
echo "Reboot to reload the stock APK metadata and remove the mounts."
echo "Affected app settings and private data were deleted."
