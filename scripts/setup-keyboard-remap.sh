#!/usr/bin/env bash
# scripts/setup-keyboard-remap.sh — run keyboard-remap.sh at login and every 5 s.
#
# Installs a login agent (~/Library/LaunchAgents/org.dotfiles.keyboard-remap.plist)
# that applies scripts/keyboard-remap.sh to PC keyboards whenever they are plugged in.
#
# Usage: setup-keyboard-remap.sh            install or update, and start it now
#        setup-keyboard-remap.sh --remove   stop it and delete the agent
set -euo pipefail

[[ "$(uname -s)" == "Darwin" ]] || { echo "macOS only."; exit 0; }

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
LABEL="org.dotfiles.keyboard-remap"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
SCRIPT="$DOTFILES/scripts/keyboard-remap.sh"
DOMAIN="gui/$(id -u)"

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true

if [[ "${1:-}" == "--remove" ]]; then
    rm -f "$PLIST"
    echo "Removed. Unplug and replug the keyboard to get its default keys back."
    exit 0
fi

[[ -f "$SCRIPT" ]] || { echo "Missing $SCRIPT"; exit 1; }
mkdir -p "$(dirname "$PLIST")"
cat > "$PLIST" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>/bin/bash</string>
        <string>$SCRIPT</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>StartInterval</key>
    <integer>5</integer>
    <key>ProcessType</key>
    <string>Background</string>
    <key>StandardOutPath</key>
    <string>/dev/null</string>
    <key>StandardErrorPath</key>
    <string>/dev/null</string>
</dict>
</plist>
PLIST

launchctl bootstrap "$DOMAIN" "$PLIST"
echo "Installed: $PLIST"
echo "PC keyboards now get Caps Lock ⇄ Control and left Alt ⇄ Windows; AltGr is untouched."
