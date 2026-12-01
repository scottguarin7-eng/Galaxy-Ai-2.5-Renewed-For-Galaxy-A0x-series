#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Post-FS-Data Setup
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

MODDIR=${0%/*}
[ -z "$MODDIR" ] && MODDIR=$(dirname "$0")

[ -f "$MODDIR/disable" ] && exit 0
[ -f "$MODDIR/remove" ] && exit 0

# Safety guard: Keep incompatible A15/flagship runtime libs removed on A0x
rm -f "$MODDIR/system/lib64/libandroid_runtime.so" \
      "$MODDIR/system/lib64/libgui.so" 2>/dev/null || true
rmdir "$MODDIR/system/lib64" 2>/dev/null || true

resolve_daemonapp_uid() {
  if [ -r /data/system/packages.list ]; then
    awk '$1 == "com.sec.android.daemonapp" { print $2; exit }' /data/system/packages.list 2>/dev/null
  fi
}

install_weather_hqbg() {
  SRC="$MODDIR/assets/weather_hqbg/SQAOptsRepo.xml"
  DIR="/data/user/0/com.sec.android.daemonapp/shared_prefs"
  [ -f "$SRC" ] || return 0
  [ -d "/data/user/0/com.sec.android.daemonapp" ] || return 0

  mkdir -p "$DIR" 2>/dev/null || return 0
  DST="$DIR/SQAOptsRepo.xml"

  # Keep any other dev options the user may already have set.
  if [ -f "$DST" ] && grep -q 'weather_dev_opts_detail_hq_bg_config' "$DST" 2>/dev/null; then
    return 0
  fi

  cp -f "$SRC" "$DST" 2>/dev/null || return 0

  REF="$DIR/com.sec.android.daemonapp_preferences.xml"
  if [ -f "$REF" ]; then
    OWN=$(stat -c '%u:%g' "$REF" 2>/dev/null)
    [ -n "$OWN" ] && chown "$OWN" "$DST" 2>/dev/null || true
    chcon --reference="$REF" "$DST" 2>/dev/null || true
  else
    APP_UID=$(resolve_daemonapp_uid)
    case "$APP_UID" in
      ''|*[!0-9]*) ;;
      *) chown "${APP_UID}:${APP_UID}" "$DST" 2>/dev/null || true ;;
    esac
    chcon u:object_r:app_data_file:s0:c512,c768 "$DST" 2>/dev/null || true
  fi

  chmod 0660 "$DST" 2>/dev/null || true
}

install_weather_hqbg

exit 0
