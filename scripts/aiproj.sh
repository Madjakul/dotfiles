#!/usr/bin/env bash
# scripts/aiproj.sh: create an agent project, ~/ai/<topic> (new-config.md, section 11).
#
#   aiproj homelab        create ~/ai/homelab, or complete it (never overwrites a file)
#   aiproj -n homelab     show what it would do
#
# (`aiproj` is an alias for `bash ~/dotfiles/scripts/aiproj.sh`.)
#
# What a project holds, whatever model you start in it:
#   AGENTS.md                      you write it: goal, context, allowed providers
#   memory/MEMORY.md, decisions.md notes every model reads and adds to
#   memory/claude/                 Claude Code's auto memory, moved here so the others see it
#   inputs/  outputs/  sessions/
#   .claude/settings.local.json    tells Claude Code where its memory goes
#   .git/                          local history, never pushed: `git diff` after a session
#                                  shows what an agent wrote
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
TEMPLATE="$DOTFILES/agents/project-template"
AI_ROOT="${AI_ROOT:-$HOME/ai}"
dry=0
if [[ "${1:-}" == "-n" ]]; then dry=1; shift; fi
topic="${1:-}"

if [[ -z "$topic" ]]; then
    echo "usage: aiproj [-n] TOPIC   (TOPIC in kebab-case, e.g. homelab, job-search)" >&2
    exit 2
fi
if ! [[ "$topic" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "aiproj: '$topic' is not kebab-case (lowercase letters, digits, single hyphens)" >&2
    exit 2
fi
command -v jq &>/dev/null || { echo "jq is missing (brew install jq)" >&2; exit 1; }

dest="$AI_ROOT/$topic"
say() { printf '  %-8s %s\n' "$1" "${2/#$HOME/\~}"; }
run() { [[ $dry -eq 1 ]] || "$@"; }

if [[ -d "$dest" ]]; then say exists "$dest"; else say created "$dest"; fi
run mkdir -p "$dest"

# Template files, each only if missing.
(cd "$TEMPLATE" && find . -type f) | sort | while IFS= read -r rel; do
    rel="${rel#./}"
    if [[ -e "$dest/$rel" ]]; then
        say kept "$dest/$rel"
    else
        say added "$dest/$rel"
        if [[ $dry -eq 0 ]]; then
            mkdir -p "$(dirname "$dest/$rel")"
            sed "s/@TOPIC@/$topic/g" "$TEMPLATE/$rel" > "$dest/$rel"
        fi
    fi
done

for d in inputs outputs sessions memory/claude; do
    [[ -d "$dest/$d" ]] || { say added "$dest/$d/"; run mkdir -p "$dest/$d"; }
done

# Claude Code: its auto memory goes into memory/claude (the value must be absolute).
settings="$dest/.claude/settings.local.json"
memdir="$dest/memory/claude"
if [[ ! -f "$settings" ]]; then
    say added "$settings"
    if [[ $dry -eq 0 ]]; then
        mkdir -p "$dest/.claude"
        jq -n --arg d "$memdir" '{autoMemoryDirectory: $d}' > "$settings"
    fi
elif [[ "$(jq -r '.autoMemoryDirectory // empty' "$settings")" == "$memdir" ]]; then
    say ok "$settings"
else
    say merged "$settings (autoMemoryDirectory added; previous copy .bak)"
    if [[ $dry -eq 0 ]]; then
        cp -p "$settings" "$settings.bak"
        jq --arg d "$memdir" '.autoMemoryDirectory = $d' "$settings.bak" > "$settings"
    fi
fi

# Claude Code ignores AGENTS.md when a CLAUDE.md sits beside it.
for f in CLAUDE.md CLAUDE.local.md .claude/CLAUDE.md; do
    [[ -e "$dest/$f" ]] && say WARNING "$dest/$f makes Claude Code ignore AGENTS.md: merge it into AGENTS.md, then delete it"
done

# Local history.
if [[ ! -d "$dest/.git" ]]; then
    say added "$dest/.git (local only)"
    if [[ $dry -eq 0 ]]; then
        git -C "$dest" init -q -b main
        printf '.DS_Store\n*.bak\n' > "$dest/.gitignore"
        git -C "$dest" add -A
        git -C "$dest" commit -q -m "aiproj: start $topic" \
            || echo "  (no first commit: set git user.name and user.email, then commit by hand)"
    fi
fi

echo
[[ $dry -eq 1 ]] && { echo "Dry run: nothing changed."; exit 0; }
echo "Next: write the goal in ${dest/#$HOME/\~}/AGENTS.md, then start claude or opencode there."
