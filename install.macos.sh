#!/usr/bin/env bash
# install.macos.sh
# Full workspace installation for macOS (Apple Silicon and Intel). Safe to run again:
# every step skips what is already there.
#
# Where things come from:
#   Xcode Command Line Tools: git, make, clang (Apple's compilers)
#   Homebrew (Brewfile):      every CLI tool and app, see ~/dotfiles/Brewfile
#   Miniforge:                conda + the base Python; your projects get their own envs
#   curl:                     Rust (rustup), Oh My Zsh (their official installers)
#
# Usage: bash install.macos.sh
#    or: bash <(curl -fsSL https://raw.githubusercontent.com/Madjakul/dotfiles/main/install.macos.sh)
#
# Written for the bash 3.2 that ships with macOS.

set -euo pipefail

DOTFILES="$HOME/dotfiles"
REPO="https://github.com/Madjakul/dotfiles.git"

step_msg()    { printf "\033[36;1m→ %s...\033[0m\n" "$1"; }
success_msg() { printf "\033[32;1m✓ %s\033[0m\n" "$1"; }
warn_msg()    { printf "\033[33;1m⚠ %s\033[0m\n" "$1"; }

printf "\n"
printf "\033[36;1m██████╗  ██████╗ ████████╗███████╗██╗██╗     ███████╗███████╗\n"
printf "\033[36;1m██╔══██╗██╔═══██╗╚══██╔══╝██╔════╝██║██║     ██╔════╝██╔════╝\n"
printf "\033[36;1m██║  ██║██║   ██║   ██║   █████╗  ██║██║     █████╗  ███████╗\n"
printf "\033[36;1m██║  ██║██║   ██║   ██║   ██╔══╝  ██║██║     ██╔══╝  ╚════██║\n"
printf "\033[36;1m██████╔╝╚██████╔╝   ██║   ██║     ██║███████╗███████╗███████║\n"
printf "\033[36;1m╚═════╝  ╚═════╝    ╚═╝   ╚═╝     ╚═╝╚══════╝╚══════╝╚══════╝\n"
printf "\033[0m\n"
printf "\033[35;1mmacOS Workspace Installer\033[0m\n\n"

[[ "$(uname)" == "Darwin" ]] || { echo "This is the macOS installer; use install.ubuntu.sh on Linux."; exit 1; }


# ══════════════════════════════════════════════════════════════
# XCODE COMMAND LINE TOOLS (git, make, compilers)
# ══════════════════════════════════════════════════════════════
if ! xcode-select -p &>/dev/null; then
    step_msg "Installing Xcode Command Line Tools (a dialog opens: click Install)"
    xcode-select --install || true
    until xcode-select -p &>/dev/null; do sleep 10; done
fi
success_msg "Xcode Command Line Tools present"


# ══════════════════════════════════════════════════════════════
# DOTFILES (cloned first: the Brewfile lives in it)
# ══════════════════════════════════════════════════════════════
if [[ ! -d "$DOTFILES/.git" ]]; then
    step_msg "Cloning dotfiles"
    git clone "$REPO" "$DOTFILES"
else
    success_msg "Dotfiles already cloned"
fi


# ══════════════════════════════════════════════════════════════
# HOMEBREW + BREWFILE
# ══════════════════════════════════════════════════════════════
if [[ -x /opt/homebrew/bin/brew ]]; then
    BREW=/opt/homebrew/bin/brew
elif [[ -x /usr/local/bin/brew ]]; then
    BREW=/usr/local/bin/brew
else
    step_msg "Installing Homebrew (asks for your password)"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    if [[ -x /opt/homebrew/bin/brew ]]; then BREW=/opt/homebrew/bin/brew; else BREW=/usr/local/bin/brew; fi
fi
eval "$("$BREW" shellenv)"

step_msg "Updating Homebrew"
brew update --quiet

step_msg "Installing everything in the Brewfile (first run takes a while)"
brew bundle --file "$DOTFILES/Brewfile" || warn_msg "Some Brewfile entries failed; rerun: brew bundle --file ~/dotfiles/Brewfile"


# ══════════════════════════════════════════════════════════════
# CONDA (Miniforge): the only Python you use
# ══════════════════════════════════════════════════════════════
# Miniforge = conda preconfigured for conda-forge. No Anaconda Terms-of-Service
# prompt, no licence question for large institutions, native arm64 builds.
# We do NOT run `conda init`: ~/.zshrc already loads conda, and `conda init` would
# write a block into ~/.zshrc, which is a link into this repository.
CONDA_ROOT=""
for d in "$HOME/miniforge3" "$HOME/miniconda3" "$HOME/anaconda3"; do
    [[ -x "$d/bin/conda" ]] && { CONDA_ROOT="$d"; break; }
done
if [[ -z "$CONDA_ROOT" ]]; then
    step_msg "Installing Miniforge"
    CONDA_ROOT="$HOME/miniforge3"
    installer="$(mktemp -d)/miniforge.sh"
    curl -fsSL "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-MacOSX-$(uname -m).sh" -o "$installer"
    bash "$installer" -b -p "$CONDA_ROOT"
    rm -f "$installer"
    success_msg "Miniforge installed in ${CONDA_ROOT/#$HOME/\~}"
else
    success_msg "Conda already installed in ${CONDA_ROOT/#$HOME/\~}"
fi

step_msg "Configuring conda"
CONDA_BIN="$CONDA_ROOT/bin/conda"
# `base` is your default Python; every project gets its own env (cenv NAME python=3.12)
"$CONDA_BIN" config --set auto_activate true 2>/dev/null \
    || "$CONDA_BIN" config --set auto_activate_base true
"$CONDA_BIN" config --set changeps1 false        # Oh My Posh already shows the env
# Every new env starts with ipython (gpustat is useless on a Mac: no NVIDIA GPU)
"$CONDA_BIN" config --remove create_default_packages gpustat 2>/dev/null || true
"$CONDA_BIN" config --show create_default_packages 2>/dev/null | grep -q ipython \
    || "$CONDA_BIN" config --add create_default_packages ipython


# ══════════════════════════════════════════════════════════════
# RUST + OH MY ZSH (official installers)
# ══════════════════════════════════════════════════════════════
if [[ ! -x "$HOME/.cargo/bin/cargo" ]]; then
    step_msg "Installing Rust"
    # --no-modify-path: ~/.zshrc already sources ~/.cargo/env
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path
else
    success_msg "Rust already installed"
fi
. "$HOME/.cargo/env"

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    step_msg "Installing Oh My Zsh"
    # KEEP_ZSHRC: never write its template ~/.zshrc; CHSH: zsh is already the macOS default
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
    success_msg "Oh My Zsh already installed"
fi


# ══════════════════════════════════════════════════════════════
# TMUX: plugin manager, layouts, terminfo
# ══════════════════════════════════════════════════════════════
[[ -d "$HOME/.tmux/plugins/tpm" ]] || git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
[[ -d "$HOME/.tmuxifier" ]]        || git clone https://github.com/jimeh/tmuxifier.git "$HOME/.tmuxifier"

# macOS ships a 2009 terminfo database without tmux-256color. Without this entry,
# Apple's own tools (less, man, top) misbehave inside tmux. Compile it from brew's ncurses.
if ! infocmp tmux-256color &>/dev/null; then
    step_msg "Installing the tmux-256color terminfo entry"
    tmp="$(mktemp)"
    "$(brew --prefix ncurses)/bin/infocmp" -x tmux-256color > "$tmp"
    /usr/bin/tic -x -o "$HOME/.terminfo" "$tmp"
    rm -f "$tmp"
fi


# ══════════════════════════════════════════════════════════════
# LINK THE DOTFILES
# ══════════════════════════════════════════════════════════════
step_msg "Linking dotfiles (conflicting files are backed up, not deleted)"
touch "$HOME/.local/bin/private_aliases" 2>/dev/null || { mkdir -p "$HOME/.local/bin"; touch "$HOME/.local/bin/private_aliases"; }
chmod 600 "$HOME/.local/bin/private_aliases"
DOTFILES="$DOTFILES" bash "$DOTFILES/scripts/stow-all.sh"

mkdir -p "$HOME/.tmuxifier/layouts"
cp -f "$DOTFILES/tmuxifier-layouts/"*.sh "$HOME/.tmuxifier/layouts/" 2>/dev/null || true

step_msg "Installing tmux plugins"
"$HOME/.tmux/plugins/tpm/bin/install_plugins" >/dev/null || warn_msg "TPM failed (press Ctrl-a I inside tmux later)"


# ══════════════════════════════════════════════════════════════
# NEOVIM: plugins and parsers, headless
# ══════════════════════════════════════════════════════════════
step_msg "Installing Neovim plugins (headless)"
nvim --headless "+Lazy! sync" +qa 2>/dev/null || true

step_msg "Installing treesitter parsers (headless)"
nvim --headless \
    "+TSInstall python lua bash c cpp cuda rust json yaml toml ini xml markdown markdown_inline bibtex rst latex dockerfile cmake make ssh_config git_config git_rebase gitattributes gitcommit gitignore vim vimdoc tmux comment" \
    "+sleep 15" +qa 2>/dev/null || true


# ══════════════════════════════════════════════════════════════
# MACOS SETTINGS (each line is reversible with `defaults delete ...`)
# ══════════════════════════════════════════════════════════════
step_msg "Applying macOS settings"
defaults write NSGlobalDomain KeyRepeat -int 2                 # fast key repeat (hjkl in Neovim)
defaults write NSGlobalDomain InitialKeyRepeat -int 15
defaults write NSGlobalDomain ApplePressAndHoldEnabled -bool false   # holding j repeats j instead of showing accents
defaults write NSGlobalDomain AppleShowAllExtensions -bool true
defaults write com.apple.finder AppleShowAllFiles -bool true   # dotfiles visible (Cmd-Shift-. toggles)
defaults write com.apple.finder ShowPathbar -bool true
defaults write com.apple.finder FXPreferredViewStyle -string "Nlsv"  # list view
defaults write com.apple.desktopservices DSDontWriteNetworkStores -bool true  # no .DS_Store on SSHFS/SMB mounts
defaults write com.apple.desktopservices DSDontWriteUSBStores -bool true
mkdir -p "$HOME/Pictures/Screenshots"
defaults write com.apple.screencapture location -string "$HOME/Pictures/Screenshots"
killall Finder SystemUIServer 2>/dev/null || true


# ══════════════════════════════════════════════════════════════
# DONE
# ══════════════════════════════════════════════════════════════
echo
success_msg "Installation complete!"
echo
echo "Next steps (new-config.md explains each one):"
echo "  1. Quit Terminal, open Kitty (Spotlight: Cmd-Space, type kitty)"
echo "  2. Put your secrets in ~/.local/bin/private_aliases (ANTHROPIC_API_KEY, OBSIDIAN_VAULT, ...)"
echo "  3. Restore your SSH keys into ~/.ssh, then: bash ~/dotfiles/scripts/setup-homelab.sh"
echo "  4. Open Tailscale from Applications and sign in"
echo "  5. Check everything: bash ~/dotfiles/scripts/dry-run.sh"
echo
