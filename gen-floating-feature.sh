#!/system/bin/sh
# Galaxy AI Renewed (A0x Edition) - Safe Floating Feature XML Generator
# Base port credit: @andrewtuff (Galaxy AI For OneUI 9.0)

MODDIR=${1:-${0%/*}}
[ -z "$MODDIR" ] && MODDIR=$(dirname "$0")

LIST="$MODDIR/floating_feature_ai.prop"
LOG="$MODDIR/floating_feature.log"
: > "$LOG"

log_line() {
  printf '%s\n' "$1" >> "$LOG"
}

if [ ! -f "$LIST" ]; then
  log_line "! Missing property file: $LIST"
  exit 1
fi

# Escape replacement string safely for sed using '|' delimiter and '&' / '\' escaping
escape_sed_repl() {
  printf '%s' "$1" | sed -e 's/[\\&|]/\\&/g'
}

patch_one() {
  REL=$1                       # e.g., system/etc/floating_feature.xml
  SRC="/$REL"                  # live source file on device
  OUT="$MODDIR/$REL"

  if [ ! -f "$SRC" ]; then
    log_line "! Source not found: $SRC"
    return 1
  fi

  if ! grep -q '</SecFloatingFeatureSet>' "$SRC" 2>/dev/null; then
    log_line "! $SRC does not contain </SecFloatingFeatureSet>"
    return 1
  fi

  mkdir -p "${OUT%/*}" || return 1
  TMP="${OUT}.tmp"
  ADD="${OUT}.add"

  cleanup_tmp() {
    rm -f "$TMP" "$ADD" 2>/dev/null || true
  }

  if ! cp "$SRC" "$TMP" 2>/dev/null; then
    log_line "! Failed to copy $SRC to $TMP"
    cleanup_tmp
    return 1
  fi
  : > "$ADD"

  REPL_COUNT=0
  ADD_COUNT=0
  DEL_COUNT=0
  SKIP_COUNT=0

  while IFS= read -r LINE || [ -n "$LINE" ]; do
    # Strip CR and leading whitespace
    LINE=$(printf '%s' "$LINE" | tr -d '\r')
    LINE=${LINE#"${LINE%%[![:space:]]*}"}

    # Skip empty lines and comments
    case "$LINE" in
      ''|'#'*) continue ;;
    esac

    # Handle delete directive (-SEC_...)
    case "$LINE" in
      -SEC_*)
        KEY=${LINE#-}
        case "$KEY" in
          *[!A-Z0-9_]*)
            log_line "skip (invalid delete key): $LINE"
            SKIP_COUNT=$((SKIP_COUNT + 1))
            continue
            ;;
        esac
        if grep -q "<$KEY>" "$TMP" 2>/dev/null; then
          sed -i "/<$KEY>.*<\/$KEY>/d" "$TMP" 2>/dev/null || true
          log_line "delete  $KEY"
          DEL_COUNT=$((DEL_COUNT + 1))
        fi
        continue
        ;;
      SEC_*=*) ;;
      *)
        log_line "skip (invalid format): $LINE"
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
        ;;
    esac

    KEY=${LINE%%=*}
    VAL=${LINE#*=}

    # Validate key format
    case "$KEY" in
      *[!A-Z0-9_]*)
        log_line "skip (invalid key): $LINE"
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
        ;;
    esac

    # A0x safety guard: skip high-risk lockscreen/wallpaper style overrides that can break wallpaper picker
    case "$KEY" in
      SEC_FLOATING_FEATURE_LOCKSCREEN_CONFIG_WALLPAPER_STYLE|SEC_FLOATING_FEATURE_GENAI_SUPPORT_TIME_WEATHER_WALLPAPER)
        log_line "skip (a0x wallpaper safety): $KEY"
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
        ;;
    esac

    # Validate XML-safe value
    case "$VAL" in
      ''|*'<'*|*'>'*|*'&'*|*'|'*)
        log_line "skip (unsafe value): $LINE"
        SKIP_COUNT=$((SKIP_COUNT + 1))
        continue
        ;;
    esac

    SAFE_VAL=$(escape_sed_repl "$VAL")

    if grep -q "<$KEY>" "$TMP" 2>/dev/null; then
      if sed -i "s|<$KEY>.*</$KEY>|<$KEY>$SAFE_VAL</$KEY>|" "$TMP" 2>/dev/null; then
        log_line "replace $KEY=$VAL"
        REPL_COUNT=$((REPL_COUNT + 1))
      else
        log_line "skip (replace failed): $KEY"
        SKIP_COUNT=$((SKIP_COUNT + 1))
      fi
    else
      printf '    <%s>%s</%s>\n' "$KEY" "$VAL" "$KEY" >> "$ADD"
      log_line "add     $KEY=$VAL"
      ADD_COUNT=$((ADD_COUNT + 1))
    fi
  done < "$LIST"

  # Remove closing tag temporarily, append new features, and close cleanly
  sed -i '/<\/SecFloatingFeatureSet>/d' "$TMP" 2>/dev/null || true
  if [ -s "$ADD" ]; then
    cat "$ADD" >> "$TMP"
  fi
  printf '</SecFloatingFeatureSet>\n' >> "$TMP"
  rm -f "$ADD" 2>/dev/null || true

  if grep -q '<SecFloatingFeatureSet>' "$TMP" 2>/dev/null && \
     [ "$(tail -n 1 "$TMP" 2>/dev/null)" = '</SecFloatingFeatureSet>' ]; then
    mv "$TMP" "$OUT"
    chmod 0644 "$OUT" 2>/dev/null || true
    log_line "ok $REL (replaced=$REPL_COUNT added=$ADD_COUNT deleted=$DEL_COUNT skipped=$SKIP_COUNT)"
    return 0
  fi

  cleanup_tmp
  log_line "! $REL error skip"
  return 1
}

DONE=0
if patch_one "system/etc/floating_feature.xml"; then
  DONE=1
fi

if [ -f /vendor/etc/floating_feature.xml ]; then
  if patch_one "system/vendor/etc/floating_feature.xml"; then
    DONE=1
  fi
fi

[ "$DONE" -eq 1 ]
