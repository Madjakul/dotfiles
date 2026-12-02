#!/usr/bin/env bash
# scripts/stow-all.sh: link the dotfiles into $HOME.
#
# Any real file standing where a link should go (a ~/.zshrc written by the Oh My Zsh
# installer, a kitty.conf kitty created on first launch...) is MOVED to
# ~/.dotfiles-backup/<date>/ first, never deleted, so stow cannot fail silently.
#
#   bash scripts/stow-all.sh                 # every package for this OS
#   bash scripts/stow-all.sh zsh tmux        # only these
#   bash scripts/stow-all.sh -n              # show what would move, change nothing
#
# Works with the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="${DOTFILES:-$(cd "$(dirname "$0")/.." && pwd)}"
dry=0
if [[ "${1:-}" == "-n" ]]; then dry=1; shift; fi

cd "$DOTFILES"
DOTFILES_REAL=$(pwd -P)

if [[ $# -gt 0 ]]; then
    pkgs=("$@")
else
    pkgs=(kitty mise ohmyposh nvim ruff tmux zsh)
    [[ "$(uname)" == "Linux" && -d rofi ]] && pkgs+=(rofi)
    [[ "$(uname)" == "Darwin" ]] && pkgs+=(ghostty aerospace)
fi

# Directories that must stay real folders. If ~/.config did not exist, stow would
# turn it into a link into the repository, and every app writing its settings
# there would write into your git checkout. ~/.config/zsh is shared with files
# that are not in the repository (private ones), so it must stay real too.
# ~/.config/mise holds only config.toml, so it may become a link: `mise use -g`
# then edits the repository's file, which is the point.
if [[ $dry -eq 0 ]]; then
    mkdir -p "$HOME/.config" "$HOME/.config/zsh" "$HOME/.local/bin"
fi

resolve_dir() { (cd "$1" 2>/dev/null && pwd -P) || true; }
inside_repo() { case "$1/" in "$DOTFILES_REAL"/*) return 0 ;; *) return 1 ;; esac; }

backup="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
moved=0

for pkg in "${pkgs[@]}"; do
    [[ -d "$pkg" ]] || continue
    while IFS= read -r -d '' src; do
        rel="${src#"$pkg"/}"
        dst="$HOME/$rel"
        [[ -e "$dst" || -L "$dst" ]] || continue

        # Already reached through a folded link into the repo (e.g. ~/.config/nvim): fine.
        parent=$(resolve_dir "$(dirname "$dst")")
        [[ -n "$parent" ]] && inside_repo "$parent" && continue

        # A link that already points into the repo: fine.
        if [[ -L "$dst" ]]; then
            link=$(readlink "$dst")
            [[ "$link" == /* ]] || link="$(dirname "$dst")/$link"
            target_dir=$(resolve_dir "$(dirname "$link")")
            [[ -n "$target_dir" ]] && inside_repo "$target_dir" && continue
        fi

        printf '  backup  ~/%s -> %s/\n' "$rel" "${backup/#$HOME/\~}"
        moved=1
        if [[ $dry -eq 0 ]]; then
            mkdir -p "$backup/$(dirname "$rel")"
            mv "$dst" "$backup/$rel"
        fi
    done < <(find "$pkg" \( -type f -o -type l \) ! -name '.DS_Store' -print0)

    if [[ $dry -eq 0 ]]; then
        stow --restow --target="$HOME" --ignore='\.DS_Store' "$pkg"
        printf '  linked  %s\n' "$pkg"
    else
        printf '  would link %s\n' "$pkg"
    fi
done

if [[ $moved -eq 1 && $dry -eq 0 ]]; then
    printf '\nReplaced files are in %s (compare, then delete).\n' "${backup/#$HOME/\~}"
fi
