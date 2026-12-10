#!/usr/bin/env bash
# install.macos.sh
# Full workspace installation for macOS (Apple Silicon and Intel). Safe to run again:
# every step skips what is already there.
#
# Where things come from:
#   Xcode Command Line Tools: git, make, clang (Apple's compilers)
#   Homebrew (Brewfile):      every CLI tool and app, see ~/dotfiles/Brewfile
#   Miniforge:                conda + the base Python; your projects get their own envs
#   mise:                     Node, Ruby and other runtimes, per project
#   curl:                     Rust (rustup), Oh My Zsh, Claude Code (official installers)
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

# Homebrew 6 refuses code from third-party taps until you trust it. Trust these
# two items by name, not their whole tap (they are listed in the Brewfile).
if brew trust --help &>/dev/null; then
    for item in macos-fuse-t/homebrew-cask/fuse-t \
                macos-fuse-t/homebrew-cask/fuse-t-sshfs; do
        brew trust --cask "$item" >/dev/null 2>&1 || warn_msg "Could not trust $item (brew trust --cask $item)"
    done
fi

step_msg "Installing everything in the Brewfile (first run takes a while; asks your password for FUSE-T)"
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
# MISE: Node and Ruby (Neovim's Copilot and Mason need Node)
# ══════════════════════════════════════════════════════════════
step_msg "Installing the runtimes listed in ~/.config/mise/config.toml"
mise install || warn_msg "mise install failed; rerun it, then: mise doctor"
eval "$(mise activate bash --shims)"   # this script sees node from here on


# ══════════════════════════════════════════════════════════════
# CLAUDE CODE: the official installer, which keeps it up to date
# ══════════════════════════════════════════════════════════════
if ! command -v claude &>/dev/null && [[ ! -x "$HOME/.local/bin/claude" ]]; then
    step_msg "Installing Claude Code"
    curl -fsSL https://claude.ai/install.sh | bash || warn_msg "Claude Code install failed (rerun: curl -fsSL https://claude.ai/install.sh | bash)"
else
    success_msg "Claude Code already installed"
fi
bash "$DOTFILES/scripts/setup-claude.sh" || warn_msg "scripts/setup-claude.sh failed"
bash "$DOTFILES/scripts/setup-agents.sh" || warn_msg "scripts/setup-agents.sh reported a problem (run it again to read it)"
if command -v rtk &>/dev/null; then
    bash "$DOTFILES/scripts/setup-rtk.sh" </dev/null || warn_msg "scripts/setup-rtk.sh failed; run it again"
fi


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
# MACOS SETTINGS: one commented line each, in scripts/macos-defaults.sh
# ══════════════════════════════════════════════════════════════
step_msg "Applying macOS settings (asks your password once: firewall, Touch ID for sudo)"
bash "$DOTFILES/scripts/macos-defaults.sh" || warn_msg "scripts/macos-defaults.sh failed; run it again"


# ══════════════════════════════════════════════════════════════
# DONE
# ══════════════════════════════════════════════════════════════
echo
success_msg "Installation complete!"
echo
echo "Next steps (new-config.md explains each one):"
echo "  1. Log out and back in (Spaces setting), then open Amethyst and Ghostty once each,"
echo "     and allow both in System Settings > Privacy & Security > Accessibility"
echo "  2. Open Firefox once, quit it, then: bash ~/dotfiles/scripts/setup-firefox.sh"
echo "  3. Your keys: bash ~/dotfiles/scripts/setup-homelab.sh  (new-config.md, section 6)"
echo "  4. Open Tailscale from Applications and sign in"
echo "  5. Check everything: bash ~/dotfiles/scripts/dry-run.sh"
echo
