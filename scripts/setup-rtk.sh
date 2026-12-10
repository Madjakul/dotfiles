#!/usr/bin/env bash
# shellcheck disable=SC2088  # "~/..." in messages is meant to be shown as typed
# scripts/setup-rtk.sh: rtk, which shortens the output of the shell commands an agent
# runs before the model reads it (new-config.md, section 11).
#
#   bash scripts/setup-rtk.sh -n    show what it would do, change nothing
#   bash scripts/setup-rtk.sh       do it (safe to run again)
#
# What it does:
#   1. checks that `rtk` is Rust Token Killer (another project on crates.io has the name)
#   2. copies agents/rtk-config.toml as rtk's config.toml if you have none: telemetry
#      off, a shorter store of full outputs, no advert
#   3. runs `rtk init -g --auto-patch` (and `--opencode` when OpenCode is installed),
#      with rtk's questions answered "no" in advance: no telemetry, no proxy in front of
#      Claude Code, no pipeline that sends content to another model. rtk then adds its
#      hook to ~/.claude/settings.json, writes ~/.claude/RTK.md and adds `@RTK.md` to
#      ~/.claude/CLAUDE.md (setup-claude.sh knows that line)
#   4. pins rtk in Homebrew: it sees every command your agents run, so it is updated
#      when you decide (new-config.md, monthly routine), not by any `brew upgrade`
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
dry=0
[[ "${1:-}" == "-n" ]] && dry=1
say() { printf '  %-8s %s\n' "$1" "$2"; }

if ! command -v rtk &>/dev/null; then
    echo "rtk is not installed: brew install rtk" >&2
    exit 1
fi
if ! rtk gain --help &>/dev/null; then
    echo "This rtk is not Rust Token Killer (another project uses the name)." >&2
    echo "Remove it ($(command -v rtk)), then: brew install rtk" >&2
    exit 1
fi
say ok "$(rtk --version 2>/dev/null | head -n 1)"

# 2. Settings
if [[ "$(uname)" == "Darwin" ]]; then
    cfg="$HOME/Library/Application Support/rtk/config.toml"
else
    cfg="${XDG_CONFIG_HOME:-$HOME/.config}/rtk/config.toml"
fi
shown="${cfg/#$HOME/\~}"
if [[ ! -f "$cfg" ]]; then
    say added "$shown"
    if [[ $dry -eq 0 ]]; then
        mkdir -p "$(dirname "$cfg")"
        install -m 600 "$DOTFILES/agents/rtk-config.toml" "$cfg"
    fi
elif cmp -s "$DOTFILES/agents/rtk-config.toml" "$cfg"; then
    say ok "$shown"
else
    # Report the one setting that matters most, read from the [telemetry] section.
    telemetry="$(awk '/^\[/ { s = $0 } s == "[telemetry]" && /^[ \t]*enabled[ \t]*=/ { sub(/.*=[ \t]*/, ""); print; exit }' "$cfg")"
    say kept "$shown is yours (rtk rewrites it); telemetry: ${telemetry:-not set}"
    [[ "$telemetry" == "true" ]] && say note "turn it off: rtk telemetry disable"
fi

# 3. Hooks
args=(init -g --auto-patch)
command -v opencode &>/dev/null && args+=(--opencode)
if [[ $dry -eq 1 ]]; then
    say preview "rtk ${args[*]} --dry-run"
    RTK_TELEMETRY_DISABLED=1 RTK_ONRAMP_DISABLED=1 rtk "${args[@]}" --dry-run
else
    say running "rtk ${args[*]}"
    RTK_TELEMETRY_DISABLED=1 RTK_ONRAMP_DISABLED=1 rtk "${args[@]}"
fi

# 4. Pin
if command -v brew &>/dev/null && brew list --formula rtk &>/dev/null; then
    if brew list --pinned 2>/dev/null | grep -qx rtk; then
        say ok "rtk pinned in Homebrew"
    else
        say pinned "rtk in Homebrew (update it on purpose: new-config.md, monthly routine)"
        [[ $dry -eq 1 ]] || brew pin rtk
    fi
fi

echo
[[ $dry -eq 1 ]] && echo "Dry run: nothing changed."
echo "Restart Claude Code and OpenCode, then check: rtk init --show"
exit 0
