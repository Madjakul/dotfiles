#!/usr/bin/env bash
# scripts/keyboard-remap.sh — PC keyboards on a Mac, without touching AltGr.
#
# On every external keyboard that is not Apple's, swap:
#   Caps Lock  ⇄  left Control     (as on the MacBook's keyboard)
#   left Alt   ⇄  left Windows     (Command next to the space bar, as on a Mac)
# The right Alt (AltGr) stays the right Option key, which types ~ @ # { [ | with
# the "French – PC" input source. System Settings cannot do this: its "Option key"
# setting changes both Alt keys at once.
#
# The mapping lives in the keyboard's driver and is lost when the keyboard is
# unplugged, so a login agent runs this every few seconds; it does nothing when
# the mapping is already there. Install the agent: scripts/setup-keyboard-remap.sh
#
# Usage: keyboard-remap.sh [-n]      -n: show what would change, change nothing
set -uo pipefail

[[ "$(uname -s)" == "Darwin" ]] || exit 0
dry=0; [[ "${1:-}" == "-n" ]] && dry=1

APPLE_VENDOR="0x5ac"
# HID usage IDs (page 7): Caps Lock 0x39, Left Control 0xE0, Left Alt 0xE2, Left GUI 0xE3.
MAPPING='{"UserKeyMapping":[
  {"HIDKeyboardModifierMappingSrc":0x700000039,"HIDKeyboardModifierMappingDst":0x7000000E0},
  {"HIDKeyboardModifierMappingSrc":0x7000000E0,"HIDKeyboardModifierMappingDst":0x700000039},
  {"HIDKeyboardModifierMappingSrc":0x7000000E2,"HIDKeyboardModifierMappingDst":0x7000000E3},
  {"HIDKeyboardModifierMappingSrc":0x7000000E3,"HIDKeyboardModifierMappingDst":0x7000000E2}
]}'
# How hidutil reports the Left GUI usage once mapped: decimal or hex.
MARK_DEC="30064771299"
MARK_HEX="0x7000000e3"

# External, non-Apple keyboards: "VendorID ProductID" pairs from the Services list.
keyboards() {
    hidutil list --matching keyboard 2>/dev/null | awk -v apple="$APPLE_VENDOR" '
        /^Services:/ { s = 1; next }
        /^Devices:/  { s = 0 }
        s && $1 ~ /^0x/ && $NF == "0" && tolower($1) != apple { print $1, $2 }
    ' | sort -u
}

while read -r vid pid; do
    [[ -n "${vid:-}" ]] || continue
    match="{\"VendorID\":$vid,\"ProductID\":$pid}"
    current="$(hidutil property --matching "$match" --get UserKeyMapping 2>/dev/null | tr 'A-F' 'a-f')"
    if [[ "$current" == *"$MARK_DEC"* || "$current" == *"$MARK_HEX"* ]]; then
        (( dry )) && echo "  ok       $vid:$pid already mapped"
        continue
    fi
    if (( dry )); then
        echo "  would map $vid:$pid"
    else
        hidutil property --matching "$match" --set "$MAPPING" >/dev/null
    fi
done < <(keyboards)
