#!/bin/bash
# Installs the morning-block LaunchAgent for the current user.
# Usage: ./install.sh [minutes]     (default 30)
#        ./install.sh --uninstall

set -euo pipefail

LABEL="com.$(whoami).selfcontrol-morning-block"
HERE="$(cd "$(dirname "$0")" && pwd)"
BIN_DIR="$HOME/.local/bin"
SCRIPT="$BIN_DIR/selfcontrol-morning-block"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
CONFIG="$HOME/.config/morning-block/config"
LOG="$HOME/Library/Logs/selfcontrol-morning-block.log"

if [[ "${1:-}" == "--uninstall" ]]; then
  launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
  rm -f "$PLIST" "$SCRIPT"
  echo "Uninstalled. Config left at $CONFIG"
  exit 0
fi

mkdir -p "$BIN_DIR" "$(dirname "$CONFIG")" "$HOME/Library/LaunchAgents"
install -m 755 "$HERE/morning-block.sh" "$SCRIPT"

if [[ ! -f "$CONFIG" || -n "${1:-}" ]]; then
  cat > "$CONFIG" <<EOF
DURATION_MINUTES=${1:-30}
DAY_STARTS_AT_HOUR=4
EOF
fi

# StartInterval jobs missed during sleep fire once on wake, so this
# catches login, wake from sleep, and opening the lid.
cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>$SCRIPT</string></array>
  <key>RunAtLoad</key><true/>
  <key>StartInterval</key><integer>120</integer>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
</dict>
</plist>
EOF

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"
echo "Installed $LABEL. Config: $CONFIG  Log: $LOG"
