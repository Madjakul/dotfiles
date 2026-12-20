#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/..." in messages is meant to be shown as typed
# scripts/setup-openrouter.sh: open one project folder to OpenRouter research agents
# (new-config.md, section 11, "OpenCode and OpenRouter").
#
#   bash scripts/setup-openrouter.sh -n investigations    show what it would do, change nothing
#   bash scripts/setup-openrouter.sh investigations       do it (safe to run again)
#
# What it installs:
#   ~/.config/opencode/plugins/searxng.ts    web search through your SearXNG (copy)
#   ~/.config/opencode/plugins/guard.ts      no web fetch to local addresses (copy)
#   ~/.config/opencode/plugins/tiny.ts       doc_read, python_run and studio_run, on the Tiny (copy)
#   ~/ai/TOPIC/opencode.jsonc                opens the folder: the EU endpoint (copy)
#   ~/ai/TOPIC/.opencode/agents/{lead,scout,critic}.md   the three agents (copy)
# all from dotfiles/agents/openrouter/. The folder ~/ai/TOPIC must already exist
# (scripts/aiproj.sh makes one). Everywhere else OpenRouter points at a dead local address
# (agents/opencode.jsonc): closed by default. To close the folder again, delete its
# opencode.jsonc and .opencode/agents/.
#
# Copies, not links: OpenCode reads them from where they stand, and you may adapt them.
# A copy is updated only while it is exactly what this script last installed (a checksum
# is kept in ~/.local/state/dotfiles/openrouter.sha256); a copy you changed is left alone.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
SRC="$DOTFILES/agents/openrouter"
MANIFEST="$HOME/.local/state/dotfiles/openrouter.sha256"
dry=0
if [[ "${1:-}" == "-n" ]]; then dry=1; shift; fi

usage() { echo "usage: bash scripts/setup-openrouter.sh [-n] TOPIC   (a folder ~/ai/TOPIC)" >&2; exit 2; }
[[ $# -eq 1 ]] || usage
topic="$1"
if [[ ! "$topic" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "TOPIC is a folder name under ~/ai: letters, digits, '.', '_' and '-'." >&2
    exit 2
fi
project="$HOME/ai/$topic"
if [[ ! -d "$project" ]]; then
    echo "~/ai/$topic does not exist: create it first (scripts/aiproj.sh), then run this again." >&2
    exit 1
fi

say() { printf '  %-9s %s\n' "$1" "$2"; }
# Not ${1/#$HOME/\~}: bash 3.2 keeps the backslash.
short() { case "$1" in "$HOME"/*) printf '~%s' "${1#"$HOME"}" ;; *) printf '%s' "$1" ;; esac; }
sha() { shasum -a 256 "$1" | awk '{print $1}'; }

# The checksum this script recorded for a file it installed, if any.
recorded() {
    [[ -f "$MANIFEST" ]] || return 0
    awk -F '\t' -v p="$1" '$2 == p { s = $1 } END { if (s) print s }' "$MANIFEST"
}

record() {
    local f="$1" tmp
    mkdir -p "$(dirname "$MANIFEST")"
    tmp="$MANIFEST.tmp"
    { [[ -f "$MANIFEST" ]] && awk -F '\t' -v p="$f" '$2 != p' "$MANIFEST"
      printf '%s\t%s\n' "$(sha "$f")" "$f"; } > "$tmp"
    mv "$tmp" "$MANIFEST"
}

# install_copy SOURCE DESTINATION
install_copy() {
    local src="$1" dst="$2"
    if [[ ! -e "$dst" ]]; then
        say added "$(short "$dst")"
    elif cmp -s "$src" "$dst"; then
        say ok "$(short "$dst")"
        [[ $dry -eq 1 || "$(recorded "$dst")" == "$(sha "$dst")" ]] || record "$dst"
        return 0
    elif [[ "$(recorded "$dst")" == "$(sha "$dst")" ]]; then
        say updated "$(short "$dst")"
    else
        say kept "$(short "$dst") is yours (compare: diff $(short "$dst") $(short "$src"))"
        return 0
    fi
    [[ $dry -eq 1 ]] && return 0
    mkdir -p "$(dirname "$dst")"
    install -m 600 "$src" "$dst"
    record "$dst"
}

echo "OpenCode (every folder)"
for p in searxng guard tiny; do
    install_copy "$SRC/plugins/$p.ts" "$HOME/.config/opencode/plugins/$p.ts"
done

echo
echo "Project ~/ai/$topic"
install_copy "$SRC/opencode.jsonc" "$project/opencode.jsonc"
for a in lead scout critic; do
    install_copy "$SRC/agents/$a.md" "$project/.opencode/agents/$a.md"
done

echo
echo "Checks"
global="$HOME/.config/opencode/opencode.jsonc"
# Asked of ssh itself (the settings it would use), not read from ~/.ssh.
if grep -qx 'user agents' <<<"$(ssh -G agents-tiny 2>/dev/null)"; then
    say ok "SSH host agents-tiny (doc_read, python_run, studio_run)"
else
    say todo "doc_read, python_run and studio_run need the SSH host agents-tiny: bash scripts/setup-homelab.sh"
fi
if grep -q 'folder-not-opened-to-openrouter' "$global" 2>/dev/null; then
    say ok "~/.config/opencode/opencode.jsonc keeps other folders closed"
else
    say WARNING "~/.config/opencode/opencode.jsonc does not close other folders: merge $(short "$DOTFILES/agents/opencode.jsonc") into it"
fi

echo
[[ $dry -eq 1 ]] && echo "Dry run: nothing changed."
echo "Start it: cd ~/ai/$topic && opencode"
exit 0
