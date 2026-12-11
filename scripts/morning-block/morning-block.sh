#!/bin/bash
# Starts a SelfControl block the first time the Mac is unlocked each day.
# launchd runs this every few minutes; a per-day stamp file makes it act once.
#
# Config (~/.config/morning-block/config):
#   DURATION_MINUTES=30
#   DAY_STARTS_AT_HOUR=4   # use before this hour counts as the previous day
#
# Flags:
#   --dry-run   print what would happen, start nothing, write no stamp
#   --force     ignore today's stamp

set -euo pipefail

CLI="/Applications/SelfControl.app/Contents/MacOS/selfcontrol-cli"
CONFIG_DIR="$HOME/.config/morning-block"
STATE_DIR="$HOME/Library/Application Support/morning-block"
BLOCKLIST_FILE="$STATE_DIR/blocklist.selfcontrol"
STAMP_FILE="$STATE_DIR/last-run-day"

DURATION_MINUTES=30
DAY_STARTS_AT_HOUR=4
if [[ -f "$CONFIG_DIR/config" ]]; then source "$CONFIG_DIR/config"; fi

DRY_RUN=0
FORCE=0
for arg in "$@"; do
  case "$arg" in
    --dry-run) DRY_RUN=1 ;;
    --force) FORCE=1 ;;
  esac
done

log() { echo "$(date '+%F %T') $*"; }

mkdir -p "$STATE_DIR"

# The "day" rolls over at DAY_STARTS_AT_HOUR, so late-night use counts as yesterday.
today=$(date -v-"${DAY_STARTS_AT_HOUR}"H +%F)

if [[ $FORCE -eq 0 && -f "$STAMP_FILE" && "$(cat "$STAMP_FILE")" == "$today" ]]; then
  exit 0
fi

# Wait for the user to be at an unlocked screen so the password dialog is visible.
if ioreg -n Root -d1 -a | grep -A1 CGSSessionScreenIsLocked | grep -q '<true/>'; then
  log "screen locked; will retry"
  exit 0
fi

if [[ ! -x "$CLI" ]]; then
  log "SelfControl CLI not found at $CLI"
  exit 1
fi

if "$CLI" is-running 2>&1 | grep -q 'YES$'; then
  log "block already running; marking $today done"
  if [[ $DRY_RUN -eq 0 ]]; then echo "$today" > "$STAMP_FILE"; fi
  exit 0
fi

# Export the blocklist currently saved in the SelfControl app.
prefs=$(mktemp -t morning-block)
trap 'rm -f "$prefs"' EXIT
defaults export org.eyebeam.SelfControl "$prefs"
blocklist_xml=$(plutil -extract Blocklist xml1 -o - "$prefs")
as_allowlist=$(plutil -extract BlockAsWhitelist raw -o - "$prefs" 2>/dev/null) || as_allowlist=false
[[ "$as_allowlist" == "1" ]] && as_allowlist=true
[[ "$as_allowlist" == "0" ]] && as_allowlist=false

plutil -create xml1 "$BLOCKLIST_FILE"
plutil -insert HostBlacklist -xml "$blocklist_xml" "$BLOCKLIST_FILE"
plutil -insert BlockAsWhitelist -bool "$as_allowlist" "$BLOCKLIST_FILE"

end_date=$(date -u -v+"${DURATION_MINUTES}"M +%Y-%m-%dT%H:%M:%SZ)

if [[ $DRY_RUN -eq 1 ]]; then
  log "dry run: would block $(plutil -extract HostBlacklist raw -o - "$BLOCKLIST_FILE") sites (allowlist=$as_allowlist) until $end_date"
  exit 0
fi

# Mark the day before prompting: cancelling the password dialog skips today.
echo "$today" > "$STAMP_FILE"

log "starting ${DURATION_MINUTES}-minute block until $end_date"
"$CLI" start --blocklist "$BLOCKLIST_FILE" --enddate "$end_date"
log "block started"
