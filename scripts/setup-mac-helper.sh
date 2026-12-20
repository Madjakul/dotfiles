#!/usr/bin/env bash
# scripts/setup-mac-helper.sh: build scripts/mac-helper.swift and start it at login.
#
# Installs ~/.local/libexec/mac-helper and a login agent
# (~/Library/LaunchAgents/org.dotfiles.mac-helper.plist). What it does: see the top of
# mac-helper.swift. It needs System Settings > Privacy & Security > Accessibility.
#
# Usage: setup-mac-helper.sh            install or update, and start it now
#        setup-mac-helper.sh --remove   stop it and delete it
set -euo pipefail

[[ "$(uname -s)" == "Darwin" ]] || { echo "macOS only."; exit 0; }

DOTFILES="${DOTFILES:-$HOME/dotfiles}"
LABEL="org.dotfiles.mac-helper"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
SOURCE="$DOTFILES/scripts/mac-helper.swift"
BINARY="$HOME/.local/libexec/mac-helper"
DOMAIN="gui/$(id -u)"

if [[ "${1:-}" == "--remove" ]]; then
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
    rm -f "$PLIST" "$BINARY"
    echo "Removed. Take mac-helper out of the Accessibility list by hand."
    exit 0
fi

# Rebuild only when the source is newer: macOS ties the permission to the exact binary.
if [[ ! -x "$BINARY" || "$SOURCE" -nt "$BINARY" ]]; then
    mkdir -p "$(dirname "$BINARY")"
    swiftc -O "$SOURCE" -F /System/Library/PrivateFrameworks -framework SkyLight -o "$BINARY"
    echo "Built: $BINARY"
    echo "If mac-helper was already in the Accessibility list, remove it there (-) and allow it again."
fi

launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null || true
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
        <string>$BINARY</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
PLIST
for _ in 1 2 3 4 5; do launchctl bootstrap "$DOMAIN" "$PLIST" 2>/dev/null && break; sleep 1; done
launchctl print "$DOMAIN/$LABEL" >/dev/null
echo "Started. Allow mac-helper in System Settings > Privacy & Security > Accessibility."
# A helper started before the permission does not notice it: restart it once allowed.
if [[ -t 0 ]]; then
    read -r -p "Once mac-helper is on in that list, press Return: " _
    launchctl kickstart -k "$DOMAIN/$LABEL"
    echo "Restarted: close a window, and its neighbour fills the space at once."
else
    echo "Then run this script again."
fi
