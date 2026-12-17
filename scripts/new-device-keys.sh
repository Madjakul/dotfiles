#!/usr/bin/env bash
# scripts/new-device-keys.sh: give THIS laptop its own homelab keys.
#
#   bash scripts/new-device-keys.sh
#
# Creates whichever of ~/.ssh/pi_ed25519, tiny_ed25519, tools_ed25519, agents_ed25519 is missing
# (existing keys are never touched), then copies the three PUBLIC halves into
# ~/homelab-keys-HOSTNAME/. Send that folder to a laptop the servers already
# accept (a USB stick, Proton Drive, a mail to yourself: public keys are not
# secret) and run there:  bash scripts/authorize-device.sh homelab-keys-HOSTNAME
#
# Why one key set per laptop: when a laptop is lost, you delete ITS lines on the
# servers and every other device keeps working. Shared keys would have to be
# replaced everywhere at once.
#
# Passphrases: pi and tiny get one (macOS keeps it in the Keychain, so you type it
# once). tools and agents get none, because their forced commands can only run the
# toolbox and the research agents' tools (doc_read, python_run) on the Tiny. agents is
# authorised on the Tiny by its own installer (homelab guide, T13), not by
# authorize-device.sh.

set -euo pipefail

host="$(hostname -s 2>/dev/null || hostname)"
me="${USER:-$(id -un)}"
host="${host%%.*}"
out="$HOME/homelab-keys-$host"
install -d -m 700 "$HOME/.ssh"

for k in pi tiny tools agents; do
    f="$HOME/.ssh/${k}_ed25519"
    if [[ -f "$f" ]]; then
        echo "  ok       ~/.ssh/${k}_ed25519 exists, left as it is"
        continue
    fi
    echo "  create   ~/.ssh/${k}_ed25519"
    if [[ "$k" == tools || "$k" == agents ]]; then
        ssh-keygen -q -t ed25519 -N '' -C "$me@$host homelab-$k" -f "$f"
    else
        echo "           choose a passphrase (asked twice); keep it in your password manager"
        ssh-keygen -q -t ed25519 -C "$me@$host homelab-$k" -f "$f"
    fi
    chmod 600 "$f"
done

install -d -m 700 "$out"
for k in pi tiny tools agents; do cp "$HOME/.ssh/${k}_ed25519.pub" "$out/"; done
echo
echo "Public keys copied to ${out/#$HOME/~}/:"
for k in pi tiny tools agents; do ssh-keygen -l -f "$out/${k}_ed25519.pub"; done
cat <<EOF

Next, on a laptop the servers already accept (your Ubuntu laptop):
  bash ~/dotfiles/scripts/authorize-device.sh ~/PATH/TO/homelab-keys-$host
Then back here:  ssh pi true && echo "pi accepts this laptop"
EOF
