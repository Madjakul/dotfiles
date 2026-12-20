#!/usr/bin/env bash
# install.ubuntu.sh — Full workspace installation for Ubuntu 22.04+
#
# Sources: apt (system), brew (CLI tools), conda (Python), curl (official installers)

set -euo pipefail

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
printf "\033[0m\n\033[35;1mUbuntu Workspace Installer\033[0m\n\n"


# ══════════════════════════════════════════════════════════════
# APT
# ══════════════════════════════════════════════════════════════
step_msg "Updating system packages"
sudo apt update && sudo apt upgrade -y

step_msg "Installing apt packages"
sudo apt install -y \
    build-essential gcc make cmake \
    curl wget git unzip zip \
    zsh stow btop ripgrep fd-find \
    font-manager gnome-tweaks gnome-shell-extensions \
    rofi sshfs luarocks libreadline-dev libfuse2


# ══════════════════════════════════════════════════════════════
# HOMEBREW
# ══════════════════════════════════════════════════════════════
if ! command -v brew &>/dev/null; then
    step_msg "Installing Homebrew"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
    echo 'eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"' >> ~/.bashrc
else
    step_msg "Updating Homebrew"
    brew update --force --quiet && brew upgrade --quiet
fi

step_msg "Installing Homebrew packages"
# All from homebrew-core: no third-party tap to trust (Homebrew 6 tap trust)
brew install neovim node fzf tmux lazygit

# oh-my-posh via official install (brew cask can have sha256 issues)
step_msg "Installing Oh My Posh"
if ! command -v oh-my-posh &>/dev/null; then
    curl -s https://ohmyposh.dev/install.sh | bash -s
else
    success_msg "Oh My Posh already installed"
fi



# ══════════════════════════════════════════════════════════════
# CONDA
# ══════════════════════════════════════════════════════════════
# An existing Miniconda/Anaconda is kept. A fresh machine gets Miniforge: conda
# preconfigured for conda-forge, without Anaconda's Terms-of-Service prompt.
# No `conda init`: ~/.zshrc loads conda itself, and `conda init` would write a
# block into ~/.zshrc, which is a link into this repository.
CONDA_ROOT=""
for d in "$HOME/miniforge3" "$HOME/miniconda3" "$HOME/anaconda3"; do
    [[ -x "$d/bin/conda" ]] && { CONDA_ROOT="$d"; break; }
done
if [[ -z "$CONDA_ROOT" ]]; then
    step_msg "Installing Miniforge"
    CONDA_ROOT="$HOME/miniforge3"
    wget -q "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-$(uname -m).sh" -O /tmp/miniforge.sh
    bash /tmp/miniforge.sh -b -p "$CONDA_ROOT"
    rm /tmp/miniforge.sh
    success_msg "Miniforge installed"
else
    success_msg "Conda already installed in $CONDA_ROOT"
fi
CONDA_BIN="$CONDA_ROOT/bin/conda"
"$CONDA_BIN" config --set auto_activate true 2>/dev/null \
    || "$CONDA_BIN" config --set auto_activate_base true

# gpustat in base (avoids needing brew python + pip)
step_msg "Installing gpustat in conda base"
"$CONDA_BIN" run -n base pip install --quiet gpustat || warn_msg "gpustat install failed"

# Every new env starts with these
step_msg "Configuring conda create_default_packages"
for pkg in gpustat ipython; do
    "$CONDA_BIN" config --show create_default_packages | grep -q "$pkg" \
        || "$CONDA_BIN" config --add create_default_packages "$pkg"
done


# ══════════════════════════════════════════════════════════════
# CURL-INSTALLED
# ══════════════════════════════════════════════════════════════
if ! command -v cargo &>/dev/null; then
    step_msg "Installing Rust"
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    . "$HOME/.cargo/env"
else
    success_msg "Rust already installed"
fi

# tree-sitter CLI (must come AFTER Rust so cargo is available)
# Cargo builds from source (works on any GLIBC); npm needs GLIBC 2.39+
step_msg "Installing tree-sitter CLI"
if ! command -v tree-sitter &>/dev/null; then
    . "$HOME/.cargo/env" 2>/dev/null || true
    sudo apt install -y libclang-dev 2>/dev/null || true
    if cargo install tree-sitter-cli; then
        success_msg "tree-sitter-cli installed via cargo"
    else
        warn_msg "Cargo build failed, trying npm"
        npm install -g tree-sitter-cli
    fi
else
    success_msg "tree-sitter CLI already installed"
fi

if ! command -v kitty &>/dev/null; then
    step_msg "Installing Kitty Terminal"
    curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin
    ln -sf "$HOME/.local/kitty.app/bin/kitty" "$HOME/.local/kitty.app/bin/kitten" "$HOME/.local/bin/"
    mkdir -p "$HOME/.local/share/applications"
    cp "$HOME/.local/kitty.app/share/applications/kitty.desktop" "$HOME/.local/share/applications/"
    cp "$HOME/.local/kitty.app/share/applications/kitty-open.desktop" "$HOME/.local/share/applications/"
    sed -i "s|Icon=kitty|Icon=$(readlink -f "$HOME")/.local/kitty.app/share/icons/hicolor/256x256/apps/kitty.png|g" \
        "$HOME/.local/share/applications/kitty"*.desktop
    sed -i "s|Exec=kitty|Exec=$(readlink -f "$HOME")/.local/kitty.app/bin/kitty|g" \
        "$HOME/.local/share/applications/kitty"*.desktop
    echo 'kitty.desktop' > "$HOME/.config/xdg-terminals.list"
    success_msg "Kitty installed"
else
    success_msg "Kitty already installed"
fi

step_msg "Setting Kitty as default terminal"
gsettings set org.gnome.desktop.default-applications.terminal exec "kitty" 2>/dev/null || true

if [[ ! -d "$HOME/.oh-my-zsh" ]]; then
    step_msg "Installing Oh My Zsh"
    # KEEP_ZSHRC: never write its template ~/.zshrc (it blocked stow); CHSH: done below
    RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
        sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
else
    success_msg "Oh My Zsh already installed"
fi

if ! command -v zoxide &>/dev/null; then
    step_msg "Installing Zoxide"
    curl -sSfL https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | sh
else
    success_msg "Zoxide already installed"
fi


# ══════════════════════════════════════════════════════════════
# FONTS
# ══════════════════════════════════════════════════════════════
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"

# Always pull the latest release (older ones miss newer glyphs, e.g. the yaml icon)
step_msg "Installing RobotoMono Nerd Font (latest)"
wget -q "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/RobotoMono.zip" -O /tmp/RobotoMono.zip
unzip -oq /tmp/RobotoMono.zip -d "$FONT_DIR"
rm /tmp/RobotoMono.zip

# Icon-only font, always the newest glyph set: kitty.conf maps every icon codepoint
# to it, so icons render even when the text font lags behind (missing yaml icon, ...)
step_msg "Installing Symbols Nerd Font (latest)"
wget -q "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/NerdFontsSymbolsOnly.zip" -O /tmp/NerdFontsSymbolsOnly.zip
unzip -oq /tmp/NerdFontsSymbolsOnly.zip -d "$FONT_DIR"
rm /tmp/NerdFontsSymbolsOnly.zip
fc-cache -f
success_msg "Nerd Fonts installed"


# ══════════════════════════════════════════════════════════════
# TMUX: Plugins + auto-install
# ══════════════════════════════════════════════════════════════
if [[ ! -d "$HOME/.tmux/plugins/tpm" ]]; then
    step_msg "Installing Tmux Plugin Manager"
    git clone https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
else
    success_msg "TPM already installed"
fi

if [[ ! -d "$HOME/.tmuxifier" ]]; then
    step_msg "Installing Tmuxifier"
    git clone https://github.com/jimeh/tmuxifier.git "$HOME/.tmuxifier"
else
    success_msg "Tmuxifier already installed"
fi


# ══════════════════════════════════════════════════════════════
# ZSH + SHELL
# ══════════════════════════════════════════════════════════════
step_msg "Setting ZSH as default shell"
# Ask the system, not $SHELL: a ~/.bashrc that execs zsh fakes $SHELL.
if [[ "$(basename "$(getent passwd "$USER" | cut -d: -f7)")" != "zsh" ]]; then
    ZSH_PATH=$(command -v zsh)
    grep -qxF "$ZSH_PATH" /etc/shells || echo "$ZSH_PATH" | sudo tee -a /etc/shells
    sudo chsh -s "$ZSH_PATH" "$USER"
fi

mkdir -p "$HOME/.local/bin"
touch "$HOME/.local/bin/private_aliases"
chmod 600 "$HOME/.local/bin/private_aliases"   # it holds API keys: readable by you only


# ══════════════════════════════════════════════════════════════
# DOTFILES: Clone, stow, and set up tmuxifier layouts
# ══════════════════════════════════════════════════════════════
if [[ ! -d "$HOME/dotfiles" ]]; then
    step_msg "Cloning dotfiles"
    git clone https://github.com/Madjakul/dotfiles.git "$HOME/dotfiles"
else
    success_msg "Dotfiles already cloned"
fi

step_msg "Linking dotfiles (conflicting files are backed up, not deleted)"
DOTFILES="$HOME/dotfiles" bash "$HOME/dotfiles/scripts/stow-all.sh"

# Instructions, skills and the `studio` command every coding agent shares
bash "$HOME/dotfiles/scripts/setup-agents.sh" || warn_msg "scripts/setup-agents.sh reported a problem (run it again to read it)"

# Copy tmuxifier layouts
step_msg "Installing tmuxifier layouts"
mkdir -p "$HOME/.tmuxifier/layouts"
cp -f "$HOME/dotfiles/tmuxifier-layouts/"*.sh "$HOME/.tmuxifier/layouts/" 2>/dev/null || true

# Install tmux plugins (needs ~/.tmux.conf, so must run after stow)
step_msg "Installing tmux plugins via TPM"
"$HOME/.tmux/plugins/tpm/bin/install_plugins" || warn_msg "TPM install failed (run Ctrl-a I in tmux later)"


# ══════════════════════════════════════════════════════════════
# NEOVIM: Headless first-run to install plugins + parsers
# ══════════════════════════════════════════════════════════════
step_msg "Installing Neovim plugins (headless)"
nvim --headless "+Lazy! sync" +qa 2>/dev/null || true

step_msg "Installing treesitter parsers (headless)"
nvim --headless \
    "+TSInstall python lua bash c cpp cuda rust json yaml toml ini xml markdown markdown_inline bibtex rst latex dockerfile cmake make ssh_config git_config git_rebase gitattributes gitcommit gitignore vim vimdoc tmux comment" \
    "+sleep 15" +qa 2>/dev/null || true


# ══════════════════════════════════════════════════════════════
# DONE
# ══════════════════════════════════════════════════════════════
echo
success_msg "Installation complete!"
echo
echo "Next steps:"
echo "  1. Log out and back in (or run: exec zsh)"
echo "  2. Open Neovim to verify plugins loaded"
echo "  3. Set ANTHROPIC_API_KEY in ~/.local/bin/private_aliases"
echo "  4. Restore your SSH keys, then: bash ~/dotfiles/scripts/setup-homelab.sh"
echo "  5. Run: bash ~/dotfiles/scripts/dry-run.sh"
echo
