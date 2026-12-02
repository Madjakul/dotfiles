#!/usr/bin/env bash
# scripts/macos-defaults.sh: the macOS settings these dotfiles rely on.
#
#   bash scripts/macos-defaults.sh -n   print every setting, change nothing
#   bash scripts/macos-defaults.sh      apply (asks your password once, for the last part)
#
# Each line is one setting with its reason. Undo one with `defaults delete DOMAIN KEY`
# (or the opposite value). Safe to run again. Some changes need a logout to show.
# Settings that macOS does not let a script change (Safari, Appearance colors,
# privacy toggles) are listed in new-config.md instead.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail
[[ "$(uname)" == "Darwin" ]] || { echo "macOS only."; exit 1; }

dry=0
[[ "${1:-}" == "-n" ]] && dry=1

# d DOMAIN KEY TYPE VALUE "why": one `defaults write`, printed first
d() {
    printf '  %-34s %-38s %s\n' "$1" "$2 = $4" "$5"
    [[ $dry -eq 1 ]] || defaults write "$1" "$2" "-$3" "$4"
}
section() { printf '\n%s\n' "$1"; }

section "Keyboard"
d NSGlobalDomain KeyRepeat int 2 "fast key repeat (hjkl in Neovim)"
d NSGlobalDomain InitialKeyRepeat int 15 "short delay before repeating"
d NSGlobalDomain ApplePressAndHoldEnabled bool false "holding j repeats j (é è à have their own AZERTY keys; ê is ^ then e)"
d NSGlobalDomain NSNavPanelExpandedStateForSaveMode bool true "Save dialogs open full size: you choose the folder every time"
d NSGlobalDomain NSNavPanelExpandedStateForSaveMode2 bool true "(same, newer key)"
d NSGlobalDomain AppleShowAllExtensions bool true "always show .pdf, .tex, .py"

section "Finder"
d com.apple.finder AppleShowAllFiles bool true "dotfiles visible (Cmd-Shift-. toggles)"
d com.apple.finder ShowPathbar bool true "path at the bottom of every window"
d com.apple.finder ShowStatusBar bool true "item count and free space"
d com.apple.finder FXPreferredViewStyle string Nlsv "list view"
d com.apple.finder _FXSortFoldersFirst bool true "folders before files, as on Linux"
d com.apple.finder FXDefaultSearchScope string SCcf "search the current folder, not the whole Mac"
d com.apple.finder FXEnableExtensionChangeWarning bool false "renaming .txt to .md does not ask"
d com.apple.finder NewWindowTarget string PfHm "new windows open your home folder"
d com.apple.desktopservices DSDontWriteNetworkStores bool true "no .DS_Store on SSHFS/SMB/NFS mounts"
d com.apple.desktopservices DSDontWriteUSBStores bool true "no .DS_Store on the external SSD"

section "Dock, Mission Control, windows (AeroSpace's recommendations)"
d com.apple.dock autohide bool true "the Dock hides; AeroSpace keeps hidden windows in a bottom corner"
d com.apple.dock show-recents bool false "no recent apps in the Dock"
d com.apple.dock minimize-to-application bool true "minimized windows go into their app icon"
d com.apple.dock mru-spaces bool false "macOS never reorders desktops by itself"
d com.apple.dock expose-group-apps bool true "Mission Control groups windows by app (readable with AeroSpace)"
d com.apple.spaces spans-displays bool true "'Displays have separate Spaces' OFF: steadier with AeroSpace (logout)"
d NSGlobalDomain NSWindowShouldDragOnGesture bool true "Ctrl-Cmd + drag moves a window from anywhere in it"

section "Screenshots"
if [[ $dry -eq 0 ]]; then mkdir -p "$HOME/Pictures/Screenshots"; fi
d com.apple.screencapture location string "$HOME/Pictures/Screenshots" "not on the Desktop"
d com.apple.screencapture type string png "lossless"
d com.apple.screencapture disable-shadow bool true "no drop shadow around window shots"

section "Odds and ends"
d com.apple.TimeMachine DoNotOfferNewDisksForBackup bool true "plugging the SSD does not pop up a Time Machine offer"
d com.apple.TextEdit RichText int 0 "TextEdit writes plain text"

section "Appearance"
printf '  %-34s %s\n' "Dark mode" "(System Events)"
[[ $dry -eq 1 ]] || osascript -e 'tell application "System Events" to tell appearance preferences to set dark mode to true' >/dev/null 2>&1 \
    || echo "    could not set dark mode by script: System Settings > Appearance > Dark"

if [[ $dry -eq 0 ]]; then
    killall Finder Dock SystemUIServer 2>/dev/null || true
fi

# ── Needs your password: firewall and Touch ID for sudo ──────────
section "Firewall and sudo (needs your password once)"
FW=/usr/libexec/ApplicationFirewall/socketfilterfw
printf '  %-34s %s\n' "Application firewall" "on, stealth mode (no reply to probes on public Wi-Fi)"
printf '  %-34s %s\n' "/etc/pam.d/sudo_local" "sudo accepts Touch ID, also inside tmux"
if [[ $dry -eq 1 ]]; then
    echo; echo "Dry run: nothing changed."; exit 0
fi

sudo -v
sudo "$FW" --setglobalstate on >/dev/null
sudo "$FW" --setstealthmode on >/dev/null

# sudo_local is Apple's file for local sudo rules: macOS updates keep it.
# pam_reattach lets Touch ID reach tmux sessions; `optional` means a missing
# module can never lock you out of sudo.
reattach="$(brew --prefix 2>/dev/null)/lib/pam/pam_reattach.so"
{
    echo "# sudo_local: written by dotfiles/scripts/macos-defaults.sh. Survives macOS updates."
    if [[ -f "$reattach" ]]; then
        echo "auth       optional       $reattach ignore_ssh"
    fi
    echo "auth       sufficient     pam_tid.so"
} | sudo tee /etc/pam.d/sudo_local >/dev/null
sudo chmod 444 /etc/pam.d/sudo_local

echo
echo "Done. Log out and back in once: the Spaces setting needs it."
