#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/..." in messages is meant to be shown as typed
# scripts/setup-agents.sh: one set of instructions and one set of skills for every
# coding agent on this machine (new-config.md, section 11).
#
#   bash scripts/setup-agents.sh -n    show what it would do, change nothing
#   bash scripts/setup-agents.sh       do it (safe to run again)
#
# What it links:
#   ~/.agents/AGENTS.md            -> dotfiles/agents/AGENTS.md (the shared instructions)
#   ~/.agents/skills/<name>        -> each skill, public or private
#   ~/.claude/skills/<name>        -> the same skills, for Claude Code
#   ~/.local/bin/studio            -> scripts/studio.py (makes files on the Tiny; skill: studio)
#   ~/.codex/AGENTS.md             -> ~/.agents/AGENTS.md   (only if Codex is installed)
#   ~/.config/opencode/AGENTS.md   -> ~/.agents/AGENTS.md   (only if OpenCode is installed)
# and copies agents/opencode.jsonc to ~/.config/opencode/ if you have none.
# Claude Code gets the instructions through ~/.claude/CLAUDE.md (scripts/setup-claude.sh).
#
# Skills come from two places:
#   dotfiles/agents/skills/<name>/           public: nothing about you in them
#   ~/code/agent-skills/skills/<name>/       private: your own clone of your private
#                                            repository (AGENT_SKILLS_DIR to change it)
# One link per skill, never one for the whole folder: an agent that writes skills would
# otherwise write straight into the public repository. A skill is linked only if its
# frontmatter `name` equals its folder's name, as the Agent Skills format requires.
#
# Never touches what it did not create: a real file in the way of an AGENTS.md link is
# moved to ~/.dotfiles-backup/<date>/; a real skill folder of yours is left alone.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
PUBLIC="$DOTFILES/agents/skills"
PRIVATE_REPO="${AGENT_SKILLS_DIR:-$HOME/code/agent-skills}"
PRIVATE="$PRIVATE_REPO/skills"
HUB="$HOME/.agents"
dry=0
[[ "${1:-}" == "-n" ]] && dry=1

say() { printf '  %-9s %s\n' "$1" "$2"; }
errors=0
backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
short() { printf '%s' "${1/#$HOME/\~}"; }

# True when a link points into one of the places this script manages.
ours() {
    case "$1" in
        "$DOTFILES"/*|"$PRIVATE"/*|"$HUB"/*) return 0 ;;
        *) return 1 ;;
    esac
}

# link TARGET LINK [file|skill]
link() {
    local target="$1" l="$2" kind="${3:-file}" current
    if [[ -L "$l" ]]; then
        current="$(readlink "$l")"
        if [[ "$current" == "$target" ]]; then say ok "$(short "$l")"; return 0; fi
        if ! ours "$current"; then
            say kept "$(short "$l") points elsewhere ($current): yours, left alone"
            return 0
        fi
        say relinked "$(short "$l")"
        [[ $dry -eq 1 ]] || rm "$l"
    elif [[ -e "$l" ]]; then
        if [[ "$kind" == skill ]]; then
            say kept "$(short "$l") is a real folder of yours: rename it or the skill"
            return 0
        fi
        say moved "$(short "$l") to $(short "$backup")/"
        [[ $dry -eq 1 ]] || { mkdir -p "$backup"; mv "$l" "$backup/"; }
    else
        say linked "$(short "$l") -> $(short "$target")"
    fi
    [[ $dry -eq 1 ]] || { mkdir -p "$(dirname "$l")"; ln -s "$target" "$l"; }
}

# The `name:` of a SKILL.md's frontmatter.
frontmatter_name() {
    awk 'NR == 1 && $0 != "---" { exit }
         NR > 1 && $0 == "---"  { exit }
         /^name:/ { sub(/^name:[ \t]*/, ""); gsub(/["\047\r]/, ""); print; exit }' "$1"
}

valid_name() {
    [[ "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]] && [[ ${#1} -le 64 ]]
}

echo "Instructions"
[[ $dry -eq 1 ]] || mkdir -p "$HUB/skills"
link "$DOTFILES/agents/AGENTS.md" "$HUB/AGENTS.md"
link "$DOTFILES/scripts/studio.py" "$HOME/.local/bin/studio"

if command -v codex &>/dev/null || [[ -d "$HOME/.codex" ]]; then
    link "$HUB/AGENTS.md" "$HOME/.codex/AGENTS.md"
fi

if command -v opencode &>/dev/null || [[ -d "$HOME/.config/opencode" ]]; then
    link "$HUB/AGENTS.md" "$HOME/.config/opencode/AGENTS.md"
    src="$DOTFILES/agents/opencode.jsonc"
    dst="$HOME/.config/opencode/opencode.jsonc"
    if [[ -f "$HOME/.config/opencode/opencode.json" && ! -f "$dst" ]]; then
        say kept "~/.config/opencode/opencode.json is yours (compare: $(short "$src"))"
    elif [[ ! -f "$dst" ]]; then
        say added "~/.config/opencode/opencode.jsonc"
        [[ $dry -eq 1 ]] || install -m 600 "$src" "$dst"
    elif cmp -s "$src" "$dst"; then
        say ok "~/.config/opencode/opencode.jsonc"
    else
        say kept "~/.config/opencode/opencode.jsonc is yours (compare: diff $(short "$dst") $(short "$src"))"
    fi
fi

echo
echo "Skills"
claude_skills="$HOME/.claude/skills"
claude_ok=1
if [[ -L "$claude_skills" ]]; then
    say warning "~/.claude/skills is itself a link: skills not linked for Claude Code"
    claude_ok=0
fi
[[ -d "$PRIVATE" ]] || say note "no private skills in $(short "$PRIVATE") (clone your agent-skills repository: new-config.md, section 11)"

seen=" "
for src_dir in "$PUBLIC" "$PRIVATE"; do
    [[ -d "$src_dir" ]] || continue
    for skill_md in "$src_dir"/*/SKILL.md; do
        [[ -f "$skill_md" ]] || continue
        dir="$(dirname "$skill_md")"
        name="$(basename "$dir")"
        if ! valid_name "$name"; then
            say ERROR "$(short "$dir"): a skill's name is lowercase letters, digits and single hyphens"
            errors=$((errors + 1)); continue
        fi
        if [[ "$(frontmatter_name "$skill_md")" != "$name" ]]; then
            say ERROR "$(short "$skill_md"): its frontmatter must say name: $name"
            errors=$((errors + 1)); continue
        fi
        case "$seen" in
            *" $name "*)
                say ERROR "skill $name exists twice (public and private): rename one"
                errors=$((errors + 1)); continue ;;
        esac
        seen="$seen$name "
        link "$dir" "$HUB/skills/$name" skill
        [[ $claude_ok -eq 1 ]] && link "$dir" "$claude_skills/$name" skill
    done
done

# Links this script made to skills that no longer exist.
for l in "$HUB"/skills/* "$claude_skills"/*; do
    [[ -L "$l" ]] || continue
    target="$(readlink "$l")"
    case "$target" in "$PUBLIC"/*|"$PRIVATE"/*) ;; *) continue ;; esac
    if [[ ! -f "$target/SKILL.md" ]]; then
        say removed "$(short "$l") (its skill is gone)"
        [[ $dry -eq 1 ]] || rm "$l"
    fi
done

if command -v hermes &>/dev/null || [[ -d "$HOME/.hermes" ]]; then
    echo
    echo "Hermes (by hand: it rewrites its own config.yaml)"
    say todo "in ~/.hermes/config.yaml, under skills: write_approval: true"
    say todo "in ~/.hermes/config.yaml, under skills: external_dirs: [~/.agents/skills]"
fi

echo
[[ $dry -eq 1 ]] && echo "Dry run: nothing changed."
if [[ $errors -gt 0 ]]; then
    echo "$errors skill(s) not linked: see ERROR above." >&2
    exit 1
fi
exit 0
