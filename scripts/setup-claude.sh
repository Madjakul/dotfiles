#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/..." in messages is meant to be shown as typed
# scripts/setup-claude.sh: Claude Code's user settings and global instructions.
#
#   bash scripts/setup-claude.sh -n    show what it would do, change nothing
#   bash scripts/setup-claude.sh       do it (safe to run again)
#
# What it does:
#   ~/.claude/                  created, mode 700 (transcripts live here, in plain text)
#   ~/.claude/settings.json     created from claude/settings.json; if you already have
#                               one, the repository's keys are ADDED to it (yours win,
#                               deny rules are merged), and the old file is kept as .bak
#   ~/.claude/CLAUDE.md         copied from claude/CLAUDE.md if you have none, or if yours
#                               is an earlier version shipped by this repository (kept as
#                               .bak); a file you edited is left alone. It imports the
#                               instructions all agents share, ~/.agents/AGENTS.md
#                               (scripts/setup-agents.sh links it)
#
# Why copies and not links (unlike the rest of the dotfiles): Claude Code writes
# these files itself (/config, /model, "don't ask again" answers). A link would put
# those writes into this public repository, or be replaced by a plain file.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
SRC="$DOTFILES/claude"
DST="$HOME/.claude"
dry=0
[[ "${1:-}" == "-n" ]] && dry=1

say() { printf '  %-8s %s\n' "$1" "$2"; }
command -v jq &>/dev/null || { echo "jq is missing (brew install jq)" >&2; exit 1; }

if [[ -d "$DST" ]]; then say ok "~/.claude/"
else [[ $dry -eq 1 ]] || install -d -m 700 "$DST"; say added "~/.claude/ (mode 700)"; fi

# settings.json
if [[ ! -f "$DST/settings.json" ]]; then
    [[ $dry -eq 1 ]] || install -m 600 "$SRC/settings.json" "$DST/settings.json"
    say added "~/.claude/settings.json"
else
    merged="$(jq -s '
        .[0] as $repo | .[1] as $mine
        | ($repo * $mine)
        | .permissions.deny = ((($repo.permissions.deny // []) + ($mine.permissions.deny // [])) | unique)
    ' "$SRC/settings.json" "$DST/settings.json")"
    # Compare with deny rules sorted: their order means nothing.
    norm='if .permissions.deny then .permissions.deny |= sort else . end'
    if [[ "$(jq -S "$norm" <<<"$merged")" == "$(jq -S "$norm" "$DST/settings.json")" ]]; then
        say ok "~/.claude/settings.json already has every key"
    else
        say merged "~/.claude/settings.json (previous copy: settings.json.bak)"
        if [[ $dry -eq 0 ]]; then
            cp -p "$DST/settings.json" "$DST/settings.json.bak"
            printf '%s\n' "$merged" > "$DST/settings.json"
        fi
    fi
fi

# CLAUDE.md
# A line `@RTK.md` is rtk's (rtk init -g adds it): it is ignored when comparing, and kept.
without_rtk() { grep -v -x '@RTK.md' "$@" || true; }

# True when FILE is, apart from rtk's line, a version of claude/CLAUDE.md that this
# repository once shipped: then it holds nothing of yours and can be updated.
is_shipped_version() {
    local mine commit
    command -v git &>/dev/null && [[ -d "$DOTFILES/.git" ]] || return 1
    mine="$(without_rtk "$1")"
    for commit in $(git -C "$DOTFILES" log --format=%H -- claude/CLAUDE.md); do
        if [[ "$(git -C "$DOTFILES" show "$commit:claude/CLAUDE.md" 2>/dev/null | without_rtk)" == "$mine" ]]; then
            return 0
        fi
    done
    return 1
}

if [[ ! -f "$DST/CLAUDE.md" ]]; then
    [[ $dry -eq 1 ]] || install -m 600 "$SRC/CLAUDE.md" "$DST/CLAUDE.md"
    say added "~/.claude/CLAUDE.md"
elif [[ "$(without_rtk "$SRC/CLAUDE.md")" == "$(without_rtk "$DST/CLAUDE.md")" ]]; then
    say ok "~/.claude/CLAUDE.md"
elif is_shipped_version "$DST/CLAUDE.md"; then
    say updated "~/.claude/CLAUDE.md (it was an earlier version from the repository; previous copy: CLAUDE.md.bak)"
    if [[ $dry -eq 0 ]]; then
        cp -p "$DST/CLAUDE.md" "$DST/CLAUDE.md.bak"
        cat "$SRC/CLAUDE.md" > "$DST/CLAUDE.md"
        if grep -q -x '@RTK.md' "$DST/CLAUDE.md.bak"; then printf '@RTK.md\n' >> "$DST/CLAUDE.md"; fi
    fi
else
    say kept "~/.claude/CLAUDE.md is yours (compare: diff ~/.claude/CLAUDE.md $SRC/CLAUDE.md)"
fi

[[ $dry -eq 1 ]] && { echo; echo "Dry run: nothing changed."; }
exit 0
