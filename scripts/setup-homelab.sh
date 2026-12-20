#!/usr/bin/env bash
# scripts/setup-homelab.sh: connect this laptop (macOS or Ubuntu) to the homelab.
# It replaces the bundle's laptop/setup-laptop.sh, from a place every new laptop
# has: your dotfiles. The repository is public, so it holds the logic and no
# value; your username, addresses and domain live in ~/.config/homelab/env.
#
#   bash scripts/setup-homelab.sh -n    show what it would do, change nothing
#   bash scripts/setup-homelab.sh       do it (safe to run again)
#
# An address, user or Tailscale name changed? Edit ~/.config/homelab/env, run this again:
# the hosts below follow it.
#
# What it sets up (each line of its report says added, ok, CHECK or MISSING):
#   ~/.config/homelab/env        created from the example on the first run, then it stops
#   ~/.ssh, ~/.ssh/config.d      mode 700
#   ~/.ssh/config                `Include config.d/*` as its first line
#   ~/.ssh/config.d/homelab      Host pi, tiny, tools, tools-tiny, agents-tiny (+ pi-ts, tiny-ts):
#                                missing blocks are added; in existing ones only HostName, User
#                                and HostKeyAlias follow the env file, any other line is yours
#   ~/.ssh/config.d/00-macos     (macOS) key passphrases kept in the Keychain
#   ~/.config/zsh/homelab*.zsh   linked from the repository (toolbox shortcuts, `hl`)
#   on the Pi and the Tiny       the description (terminfo) of the terminals installed here, Ghostty
#                                or kitty, in your ~/.terminfo there, when the server lacks it
# What it checks: the four keys, Tailscale, that your domain resolves to the Pi,
# and that `ssh pi` and `ssh tiny` answer. It ends with what only you can do.
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
H="${HOME:?HOME is not set}"
ENV_FILE="$H/.config/homelab/env"
OS="$(uname)"
dry=0
[[ "${1:-}" == "-n" ]] && dry=1

say()   { printf '  %-8s %s\n' "$1" "$2"; }
tilde() { printf '%s' "${1/#$H/\~}"; }
run()   { [[ $dry -eq 1 ]] || "$@"; }
todo=()
add_todo() { todo+=("$1"); }

# ── 1. Private values ──────────────────────────────────────────
echo "Values"
if [[ ! -f "$ENV_FILE" ]]; then
    if [[ $dry -eq 1 ]]; then
        say would "create $(tilde "$ENV_FILE") from scripts/homelab.env.example"
        echo; echo "Dry run: the real run stops here until you fill in that file."; exit 0
    fi
    install -d -m 700 "$(dirname "$ENV_FILE")"
    install -m 600 "$DOTFILES/scripts/homelab.env.example" "$ENV_FILE"
    say added "$(tilde "$ENV_FILE")"
    echo
    echo "Fill in your values (the homelab guide, section 2), then run this again:"
    echo "  nvim $(tilde "$ENV_FILE")"
    exit 0
fi

# Read KEY=value lines as text (never sourced: the file cannot run code).
HOMELAB_USER="" PI_HOST="" TINY_HOST="" HOMELAB_DOMAIN="" PI_TS_NAME="" TINY_TS_NAME=""
while IFS='=' read -r key val || [[ -n "$key" ]]; do
    key="${key//[[:space:]]/}"
    [[ -z "$key" || "$key" == \#* ]] && continue
    val="${val%%#*}"                                       # strip a trailing comment
    val="$(printf '%s' "$val" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//' -e "s/^['\"]//" -e "s/['\"]$//")"
    case "$key" in
        HOMELAB_USER|PI_HOST|TINY_HOST|HOMELAB_DOMAIN|PI_TS_NAME|TINY_TS_NAME) eval "$key=\$val" ;;
    esac
done < "$ENV_FILE"

for v in HOMELAB_USER PI_HOST TINY_HOST HOMELAB_DOMAIN; do
    val="${!v}"
    if [[ -z "$val" || "$val" == *X.X* || "$val" == YOUR_* || "$val" == example.org ]]; then
        echo "$(tilde "$ENV_FILE"): $v still holds the placeholder. Fill it in, then run again." >&2
        exit 1
    fi
done
say ok "$(tilde "$ENV_FILE"): $HOMELAB_USER, Pi $PI_HOST, Tiny $TINY_HOST, $HOMELAB_DOMAIN"

# ── 2. SSH configuration ───────────────────────────────────────
echo "SSH"
for d in "$H/.ssh" "$H/.ssh/config.d"; do
    if [[ -d "$d" ]]; then say ok "$(tilde "$d")/"
    else run install -d -m 700 "$d"; say added "$(tilde "$d")/"; fi
done

# `Include` must come before any Host block, or it only applies inside the last one.
cfg="$H/.ssh/config"
if [[ -f "$cfg" ]] && grep -qiE '^[[:space:]]*Include[[:space:]]+(~/\.ssh/)?config\.d/\*' "$cfg"; then
    first=$(grep -vE '^[[:space:]]*(#|$)' "$cfg" | head -n 1)
    if printf '%s' "$first" | grep -qiE '^[[:space:]]*Include'; then
        say ok "$(tilde "$cfg"): Include config.d/*"
    else
        say CHECK "$(tilde "$cfg"): move 'Include config.d/*' above every Host line"
    fi
else
    if [[ $dry -eq 0 ]]; then
        old=$( [[ -f "$cfg" ]] && cat "$cfg" || true )
        # Written through the same path, so a symlinked config stays a symlink.
        { printf 'Include config.d/*\n'; [[ -n "$old" ]] && printf '\n%s\n' "$old"; } > "$cfg.hl-new"
        cat "$cfg.hl-new" > "$cfg" && rm -f "$cfg.hl-new"
        chmod 600 "$cfg"
    fi
    say added "$(tilde "$cfg"): Include config.d/* as the first line"
fi

# macOS: remember key passphrases in the Keychain, so you type each one once, ever.
if [[ "$OS" == "Darwin" ]]; then
    mac="$H/.ssh/config.d/00-macos"
    if [[ -f "$mac" ]]; then say ok "$(tilde "$mac")"
    else
        [[ $dry -eq 0 ]] && cat > "$mac" <<'EOF'
# macOS only (written by dotfiles/scripts/setup-homelab.sh): load keys into the agent
# on first use and keep their passphrases in the login Keychain.
Host *
    AddKeysToAgent yes
    UseKeychain yes
EOF
        run chmod 600 "$mac"
        say added "$(tilde "$mac"): passphrases kept in the Keychain"
    fi
fi

hl="$H/.ssh/config.d/homelab"
[[ -f "$hl" ]] || run install -m 600 /dev/null "$hl"

# sync_host NAME HOSTNAME USER [HOSTKEYALIAS]: print the file with that block's three
# values taken from the env file. Only a block whose Host line names NAME alone.
sync_host() {
    awk -v n="$1" -v h="$2" -v u="$3" -v a="${4:-}" '
        tolower($1) == "host" || tolower($1) == "match" { mine = (tolower($1) == "host" && NF == 2 && $2 == n) }
        mine && tolower($1) == "hostname"               { sub(/[^ \t]+[ \t]*$/, h) }
        mine && tolower($1) == "user"                   { sub(/[^ \t]+[ \t]*$/, u) }
        mine && tolower($1) == "hostkeyalias" && a != "" { sub(/[^ \t]+[ \t]*$/, a) }
        { print }' "$hl"
}

# add_host NAME HOSTNAME USER KEY COMMENT [HOSTKEYALIAS]
add_host() {
    local new
    if [[ -f "$hl" ]] && grep -qE "^[[:space:]]*Host[[:space:]]+(.*[[:space:]])?$1([[:space:]]|\$)" "$hl"; then
        new=$(sync_host "$1" "$2" "$3" "${6:-}")
        if [[ "$new" == "$(cat "$hl")" ]]; then
            say ok "$(tilde "$hl"): Host $1"
        else
            [[ $dry -eq 1 ]] || printf '%s\n' "$new" > "$hl"
            say updated "$(tilde "$hl"): Host $1 -> $2 (ssh asks you to confirm a new address once)"
        fi
        return
    fi
    if [[ $dry -eq 0 ]]; then
        {
            printf '\n# %s\nHost %s\n    HostName %s\n    User %s\n    IdentityFile ~/.ssh/%s\n    IdentitiesOnly yes\n' \
                "$5" "$1" "$2" "$3" "$4"
            # Same host key as the LAN name: no second "authenticity can't be established" prompt
            [[ -n "${6:-}" ]] && printf '    HostKeyAlias %s\n' "$6"
        } >> "$hl"
    fi
    say added "$(tilde "$hl"): Host $1"
}
add_host pi         "$PI_HOST"   "$HOMELAB_USER" pi_ed25519    "Your login on the Pi"
add_host tiny       "$TINY_HOST" "$HOMELAB_USER" tiny_ed25519  "Your login on the Tiny"
add_host tools      "$PI_HOST"   tools           tools_ed25519 "The toolbox on the Pi: this key runs the tools and nothing else"
add_host tools-tiny "$TINY_HOST" tools           tools_ed25519 "The toolbox's second copy, on the Tiny (same key)"
add_host agents-tiny "$TINY_HOST" agents        agents_ed25519 "OpenCode's research agents: documents and sealed Python on the Tiny, nothing else"
[[ -n "$PI_TS_NAME" ]]   && add_host pi-ts   "$PI_TS_NAME"   "$HOMELAB_USER" pi_ed25519   "The Pi through Tailscale, from any network" "$PI_HOST"
[[ -n "$TINY_TS_NAME" ]] && add_host tiny-ts "$TINY_TS_NAME" "$HOMELAB_USER" tiny_ed25519 "The Tiny through Tailscale, from any network" "$TINY_HOST"

# ── 3. Keys ────────────────────────────────────────────────────
echo "Keys"
missing=0
for k in pi tiny tools agents; do
    f="$H/.ssh/${k}_ed25519"
    if [[ ! -f "$f" ]]; then
        say MISSING "$(tilde "$f")"
        missing=1; continue
    fi
    perm=$(stat -c '%a' "$f" 2>/dev/null || stat -f '%Lp' "$f")   # GNU first, then BSD/macOS
    if [[ "$perm" != "600" && "$perm" != "400" ]]; then
        run chmod 600 "$f"; say fixed "$(tilde "$f"): mode $perm -> 600 (ssh refuses readable keys)"
    elif [[ "$k" != tools && "$k" != agents ]] && ssh-keygen -y -P '' -f "$f" &>/dev/null; then
        say ok "$(tilde "$f") (no passphrase: ssh-keygen -p -f $(tilde "$f"))"
    else
        say ok "$(tilde "$f")"
    fi
done
[[ $missing -eq 1 ]] && add_todo "Keys: a new laptop gets its own (bash scripts/new-device-keys.sh, then scripts/authorize-device.sh on a laptop the servers accept); to bring back this laptop's own keys, restore them from your password manager (chmod 600 each). Then run this again."

# ── 4. Shell shortcuts ─────────────────────────────────────────
echo "Shell"
need_stow=0
for f in homelab-tools.zsh homelab.zsh; do
    dst="$H/.config/zsh/$f"
    if [[ -L "$dst" ]]; then say ok "$(tilde "$dst") -> repository"
    else need_stow=1; say link "$(tilde "$dst")$( [[ -e "$dst" ]] && echo ' (your copy is backed up first)')"; fi
done
if [[ $need_stow -eq 1 && $dry -eq 0 ]]; then
    DOTFILES="$DOTFILES" bash "$DOTFILES/scripts/stow-all.sh" zsh | sed 's/^/  /'
fi
if [[ ! -L "$H/.zshrc" ]]; then
    say CHECK "~/.zshrc is not the repository's: bash $(tilde "$DOTFILES")/scripts/stow-all.sh zsh"
fi

# ── 5. Tailscale ───────────────────────────────────────────────
echo "Tailscale"
TS=""
if command -v tailscale &>/dev/null; then TS=tailscale
elif [[ -x /Applications/Tailscale.app/Contents/MacOS/Tailscale ]]; then TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
fi
if [[ -z "$TS" ]]; then
    say MISSING "Tailscale"
    if [[ "$OS" == "Darwin" ]]; then
        add_todo "Install Tailscale: brew install --cask tailscale-app, open it, sign in."
    else
        add_todo "Install Tailscale: curl -fsSL https://tailscale.com/install.sh | sh && sudo tailscale up --accept-routes"
    fi
elif ! "$TS" status &>/dev/null; then
    say CHECK "Tailscale installed but not connected"
    if [[ "$OS" == "Darwin" ]]; then add_todo "Open Tailscale (menu bar icon) and sign in with your usual account."
    else add_todo "sudo tailscale up --accept-routes"; fi
else
    prefs=$("$TS" debug prefs 2>/dev/null || true)
    say ok "connected as $("$TS" status --self=true --peers=false 2>/dev/null | awk 'NR==1{print $2}')"
    if printf '%s' "$prefs" | grep -q '"RouteAll": true'; then say ok "home subnet routes accepted"
    else
        say CHECK "home subnet routes not accepted (needed away from home)"
        if [[ "$OS" == "Darwin" ]]; then add_todo "Tailscale menu > Settings: tick 'Use Tailscale subnets'."
        else add_todo "sudo tailscale set --accept-routes"; fi
    fi
    if printf '%s' "$prefs" | grep -q '"CorpDNS": true'; then say ok "Tailscale DNS on (your AdGuards answer for $HOMELAB_DOMAIN)"
    else
        say CHECK "Tailscale DNS off"
        if [[ "$OS" == "Darwin" ]]; then add_todo "Tailscale menu > Settings: tick 'Use Tailscale DNS settings'."
        else add_todo "sudo tailscale set --accept-dns  (or keep the per-Wi-Fi DNS of guide 4.14)"; fi
    fi
fi

# ── 6. Names and connections ───────────────────────────────────
echo "Reaching the lab"
resolve() {
    if [[ "$OS" == "Darwin" ]]; then
        # dscacheutil asks the way apps ask (dig and nslookup bypass macOS's resolver)
        dscacheutil -q host -a name "$1" 2>/dev/null | awk '/^ip_address:/{print $2; exit}'
    else
        getent ahostsv4 "$1" 2>/dev/null | awk 'NR==1{print $1}'
    fi
}
ip=$(resolve "tools.$HOMELAB_DOMAIN" || true)
if [[ "$ip" == "$PI_HOST" ]]; then
    say ok "tools.$HOMELAB_DOMAIN -> $ip (the Pi: local names work)"
else
    say CHECK "tools.$HOMELAB_DOMAIN -> ${ip:-nothing} (expected $PI_HOST)"
    if [[ "$OS" == "Darwin" ]]; then
        add_todo "Local names: turn on 'Use Tailscale DNS settings' in Tailscale (works at home and away)."
    else
        add_todo "Local names: at home, guide 4.14 (nmcli, DNS $PI_HOST $TINY_HOST); away, tailscale set --accept-dns."
    fi
fi
# Terminal names (TERM) this laptop may send: from what is installed, because inside tmux
# $TERM names tmux, not the terminal. A server that does not know the name gets no
# bracketed paste in bash: a pasted block stops early and long lines arrive cut.
terms=()
add_term() {
    [[ "$1" =~ ^[A-Za-z0-9._+-]+$ && "$1" != dumb && " ${terms[*]-} " != *" $1 "* ]] || return 0
    terms+=("$1")
}
if [[ -d /Applications/Ghostty.app ]] || command -v ghostty &>/dev/null; then add_term xterm-ghostty; fi
if [[ -d /Applications/kitty.app || -d "$H/.local/kitty.app" ]] || command -v kitty &>/dev/null; then add_term xterm-kitty; fi
add_term "${TERM:-dumb}"

# describe_term NAME: its description, looked up where the apps keep it (trailing : = then the default places)
describe_term() {
    TERMINFO_DIRS="/Applications/Ghostty.app/Contents/Resources/terminfo:/Applications/kitty.app/Contents/Resources/kitty/terminfo:$H/.local/kitty.app/lib/kitty/terminfo:" \
        infocmp -x "$1" 2>/dev/null
}

# teach_terms HOST: give the server the descriptions it lacks (no sudo: your own ~/.terminfo there)
teach_terms() {
    local t desc unknown sent=0
    unknown=$(ssh -o BatchMode=yes -o ConnectTimeout=5 "$1" \
        "for t in ${terms[*]}; do infocmp \"\$t\" >/dev/null 2>&1 || echo \"\$t\"; done" </dev/null 2>/dev/null) || return 0
    for t in ${terms[@]+"${terms[@]}"}; do
        if [[ $'\n'"$unknown"$'\n' != *$'\n'"$t"$'\n'* ]]; then say ok "$1 knows $t"; continue; fi
        if desc=$(describe_term "$t") && printf '%s\n' "$desc" | ssh -o BatchMode=yes -o ConnectTimeout=5 "$1" 'tic -x -' 2>/dev/null; then
            say added "$1: $t (log out and in again there)"; sent=1
        else
            say CHECK "$1 does not know $t, and sending it failed (meanwhile: TERM=xterm-256color ssh $1)"
        fi
    done
    [[ $sent -eq 0 ]] || add_todo "Programs run with sudo on $1 (sudo nano) look elsewhere: ssh -t $1 'sudo cp -r ~/.terminfo/. /etc/terminfo/'"
}

if [[ $dry -eq 0 ]]; then
    for h in pi tiny; do
        if ssh -o BatchMode=yes -o ConnectTimeout=5 "$h" true 2>/dev/null; then
            say ok "ssh $h"
            teach_terms "$h"
        else
            say CHECK "ssh $h does not answer without a prompt (key passphrase? run: ssh $h)"
        fi
    done
fi

# ── 7. What only you can do ────────────────────────────────────
cat <<EOF

By hand (the script cannot do these for you):
EOF
for t in ${todo[@]+"${todo[@]}"}; do printf '  - %s\n' "$t"; done
cat <<EOF
  - Firefox: run scripts/setup-firefox.sh (it makes Firefox use the system DNS, so your
    names resolve). Without it: Settings > Privacy & Security > DNS over HTTPS > Off.
  - Zotero: Settings > Sync > File Syncing: WebDAV, https://dav.$HOMELAB_DOMAIN, user zotero.
  - Obsidian: open the vault folder, then Self-hosted LiveSync > "Use a Setup URI".
    Add  export OBSIDIAN_VAULT="\$HOME/path/to/vault"  to ~/.local/bin/private_aliases for Neovim.
  - Git: clone your repositories from https://git.$HOMELAB_DOMAIN (token from your password manager).
  - Test: hl ps, then toolson tiny and meta on any photo, toolson pi.
EOF
[[ $dry -eq 1 ]] && { echo; echo "Dry run: nothing changed. Run without -n to apply."; }
exit 0
