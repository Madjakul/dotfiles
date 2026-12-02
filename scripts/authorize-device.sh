#!/usr/bin/env bash
# scripts/authorize-device.sh: let a new laptop into the homelab.
#
#   bash scripts/authorize-device.sh DIR       DIR = the homelab-keys-HOST folder
#   bash scripts/authorize-device.sh -n DIR    check the keys, change nothing
#
# Run it on a laptop the servers ALREADY accept (it uses its `ssh pi` and `ssh tiny`).
# DIR comes from scripts/new-device-keys.sh on the new laptop and holds
# pi_ed25519.pub, tiny_ed25519.pub and tools_ed25519.pub.
#
# What it adds (only lines that are not there yet; nothing is ever removed):
#   Pi    ~/.ssh/authorized_keys                 pi_ed25519.pub
#   Tiny  ~/.ssh/authorized_keys                 tiny_ed25519.pub
#   Pi and Tiny  /var/lib/tools/.ssh/authorized_keys
#         restrict,command="/opt/toolbox/bin/toolbox-ssh" + tools_ed25519.pub
#         (needs sudo on each server: you type your server password, not a key)
# Every line is built from the .pub file itself: nothing is pasted.
#
# To revoke a laptop later: delete the lines ending in its comment
# (USER@HOST homelab-pi, -tiny, -tools) from those same three files.

set -euo pipefail

dry=0
[[ "${1:-}" == "-n" ]] && { dry=1; shift; }
dir="${1:?usage: authorize-device.sh [-n] DIR}"
[[ -d "$dir" ]] || { echo "No folder $dir" >&2; exit 1; }
TOOLS_CMD='/opt/toolbox/bin/toolbox-ssh'

# 1. Each file must be exactly one ed25519 public key.
for k in pi tiny tools; do
    f="$dir/${k}_ed25519.pub"
    [[ -f "$f" ]] || { echo "Missing $f" >&2; exit 1; }
    [[ "$(grep -c . "$f")" -eq 1 ]] || { echo "$f must hold exactly one line" >&2; exit 1; }
    grep -q '^ssh-ed25519 ' "$f" || { echo "$f is not an ed25519 public key" >&2; exit 1; }
    ssh-keygen -l -f "$f" >/dev/null || { echo "$f does not parse" >&2; exit 1; }
    printf '  ok       %s\n' "$(ssh-keygen -l -f "$f")"
done
[[ $dry -eq 1 ]] && { echo; echo "Dry run: keys are valid, nothing sent."; exit 0; }

# 2. Your own login on each server: append the line unless it is already there.
add_login() {   # add_login HOST PUBFILE
    printf '  %-8s ' "$1"
    command ssh "$1" \
        'umask 077; mkdir -p ~/.ssh; touch ~/.ssh/authorized_keys
         IFS= read -r k
         if grep -qxF "$k" ~/.ssh/authorized_keys; then echo "login key already there"
         else printf "%s\n" "$k" >> ~/.ssh/authorized_keys && echo "login key added"; fi' < "$2"
}
add_login pi   "$dir/pi_ed25519.pub"
add_login tiny "$dir/tiny_ed25519.pub"

# 3. The toolbox key, with its forced command, for the `tools` user on both servers.
line="$(printf 'restrict,command="%s" %s' "$TOOLS_CMD" "$(cat "$dir/tools_ed25519.pub")")"
for h in pi tiny; do
    printf '  %-8s toolbox key: ' "$h"
    printf '%s\n' "$line" | command ssh "$h" 'umask 077; cat > ~/.tools_key_line.new'
    # -t gives sudo a terminal for your password; the line travels as a file, not stdin.
    command ssh -t "$h" '
        f=/var/lib/tools/.ssh/authorized_keys; l=$HOME/.tools_key_line.new
        if sudo grep -qxF -f "$l" "$f"; then echo "already there"
        else sudo tee -a "$f" < "$l" > /dev/null && echo "added"; fi
        rm -f "$l"'
done

cat <<'EOF'

Done. On the new laptop:
  ssh pi true && ssh tiny true && echo "logins work"
  command ssh tools help            # lists the tools: the toolbox key works
The first connection asks you to confirm each server's fingerprint. Compare it with
this laptop's record:  ssh-keygen -lF <the server's address>
EOF
