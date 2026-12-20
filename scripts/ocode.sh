#!/usr/bin/env bash
# shellcheck disable=SC2088,SC2097,SC2098  # "~/..." in messages is meant to be shown as typed
# scripts/ocode.sh: OpenCode with extra folders, like `claude --add-dir`
# (new-config.md, section 11, "OpenCode and OpenRouter").
#
#   cd ~/ai/care && ocode                          the project alone
#   ocode --add-dir ~/ai/career ~/code/x           the project, plus these, read AND write
#                                                  (every folder up to the next option, or --)
#   ocode -n --add-dir ~/ai/career                 show the rules, start nothing
#   ocode --add-dir ~/ai/career --continue         anything else goes to opencode
#
# (`ocode` is an alias for `bash ~/dotfiles/scripts/ocode.sh`.)
#
# Start it in a folder of ~/ai. A project not yet open to OpenRouter is opened first
# (scripts/setup-openrouter.sh). The extra folders hold for this launch only: they are
# passed in OPENCODE_CONFIG_CONTENT, whose rules come after the lead agent's own, and
# OpenCode uses the last rule that matches. --standalone because the background service
# would not see that variable. What the agent reads goes to OpenRouter.
#
# Stays closed whatever folder you give: keys, tokens, .env files. A folder that contains
# such a place (your home) is refused: the search tool is not bound by the read rules.
# ~/Documents/40-admin opens only when you name it or a folder in it (~/Documents is refused).
# Never written: .git, agent settings, and AGENTS.md (agents propose changes to it).
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
die() { echo "ocode: $1" >&2; exit "${2:-1}"; }

dry=0 dirs=() rest=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        -n) dry=1; shift ;;
        --add-dir) [[ $# -ge 2 && -n "$2" ]] || die "--add-dir needs a folder" 2
            [[ "$2" != -* ]] || die "--add-dir needs a folder, not $2" 2
            shift
            while [[ $# -gt 0 && "$1" != -* ]]; do dirs+=("$1"); shift; done ;;
        --add-dir=*) dirs+=("${1#*=}"); shift ;;
        --help|-h) sed -n '3,27s/^# \{0,1\}//p' "$0"; exit 0 ;;
        --) shift; rest+=("$@"); break ;;
        *) rest+=("$1"); shift ;;
    esac
done
command -v jq &>/dev/null || die "jq is missing (brew install jq)"
command -v opencode &>/dev/null || die "opencode is missing (brew bundle --file ~/dotfiles/Brewfile)"

# Real paths: OpenCode resolves links before it compares a path with the rules.
real=()
for d in ${dirs[@]+"${dirs[@]}"}; do
    case "$d" in "~") d="$HOME" ;; "~/"*) d="$HOME/${d#\~/}" ;; esac    # --add-dir=~/x arrives unexpanded
    [[ -d "$d" ]] || die "no such folder: $d"
    d="$(cd "$d" && pwd -P)"
    case "$d" in
        /) die "refusing to add the whole disk" ;;
        *[*?]*) die "'*' and '?' in a folder name would act as wildcards: $d" ;;
    esac
    for s in .ssh .gnupg .aws .config/homelab .config/gh .local/bin .local/share/opencode .claude Library; do
        s="$(cd "$HOME" && pwd -P)/$s"
        if [[ "$s/" == "$d"/* || "$d/" == "$s"/* ]]; then die "$d holds or is a private place ($s): give a narrower folder"; fi
    done
    admin="$(cd "$HOME" && pwd -P)/Documents/40-admin"
    if [[ "$admin" == "$d"/* ]]; then die "$d holds $admin: name that folder itself, or a narrower one"; fi
    real+=("$d")
done

# The project: the folder of ~/ai we are in, or any folder already opened by hand.
here="$(pwd -P)"; ai="$(cd "$HOME/ai" 2>/dev/null && pwd -P || true)"
if [[ -n "$ai" && "$here" == "$ai"/* ]]; then
    topic="${here#"$ai"/}"; topic="${topic%%/*}"; project="$ai/$topic"
    if [[ ! -f "$project/opencode.jsonc" || ! -f "$project/.opencode/agents/lead.md" ]]; then
        if [[ $dry -eq 1 ]]; then echo "would open ~/ai/$topic to OpenRouter (scripts/setup-openrouter.sh)"
        else DOTFILES="$DOTFILES" bash "$DOTFILES/scripts/setup-openrouter.sh" "$topic"; fi
    fi
elif [[ -f "$here/opencode.jsonc" ]]; then project="$here"
else die "start in a folder of ~/ai (cd ~/ai/TOPIC), and give the others with --add-dir"
fi

config=$(jq -n --arg home "$HOME" '
    def rule($a; $r; $e): { action: $a, resource: $r, effect: $e };
    ($ARGS.positional) as $dirs
    | if ($dirs | length) == 0 then {} else
      { references: ($dirs | to_entries | map({ key: "added-\(.key + 1)-\(.value | split("/") | last | gsub("[^A-Za-z0-9-]"; "-"))",
                     value: { path: .value, description: "Folder the user added: read it, write in it when asked." } }) | from_entries),
        agents: { lead: { permissions: (
          [ ("read", "edit") | rule(.; $home + "/Documents/40-admin/*"; "deny") ]      # first, so that naming a folder in it wins
          + [ $dirs[] | (., . + "/*") | rule("external_directory"; .; "allow"), rule("read"; .; "allow"), rule("edit"; .; "allow") ]
          + [ ("/.ssh/*", "/.gnupg/*", "/.aws/*", "/.config/homelab/*", "/.config/gh/*", "/.local/bin/private_aliases", "/.git-credentials",
               "/.netrc", "/.local/share/opencode/*", "/.claude/*", "/.claude.json", "/Library/*")
              | rule("read"; $home + .; "deny"), rule("edit"; $home + .; "deny") ]
          + [ ("*.env", "*.env.*") | rule("read"; .; "deny"), rule("edit"; .; "deny") ]
          + [ ("*/.git/*", "*/.claude/*", "*/.opencode/*", "*/opencode.json*", "*/AGENTS.md", "*/CLAUDE.md") | rule("edit"; .; "deny") ]
        ) } } }
      end' --args ${real[@]+"${real[@]}"})

echo "project: ${project/#$HOME/~}   (reports in outputs/, conversations in sessions/)"
for d in ${real[@]+"${real[@]}"}; do echo "added:   ${d/#$HOME/~}   (read and write)"; done
if [[ $dry -eq 1 ]]; then printf '%s\n' "$config"; echo "Dry run: nothing started."; exit 0; fi

cd "$project"
[[ ${#real[@]} -eq 0 ]] || export OPENCODE_CONFIG_CONTENT="$config"
exec opencode --standalone ${rest[@]+"${rest[@]}"}
