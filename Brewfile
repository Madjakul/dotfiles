# Brewfile: everything the macOS workspace needs, in one declarative list.
#
#   brew bundle --file ~/dotfiles/Brewfile            install what is missing
#   brew bundle check --file ~/dotfiles/Brewfile      is anything missing?
#   brew bundle cleanup --file ~/dotfiles/Brewfile    list what is installed but NOT listed here
#
# Python is deliberately absent: Python comes from conda (Miniforge, installed by
# install.macos.sh), so the system stays clean. Optional apps live in Brewfile.extras.
# No third-party taps: Homebrew 6 asks you to trust each tap, and everything below is
# in homebrew-core or the official cask repository.

# ====== Shell & terminal ======
brew "git"
brew "stow"           # symlinks the dotfiles into $HOME
brew "tmux"
brew "ncurses"        # provides the tmux-256color terminfo macOS lacks
brew "fzf"
brew "zoxide"
brew "oh-my-posh"
brew "ripgrep"
brew "fd"
brew "btop"
brew "coreutils"      # GNU ls (gls) so colors and fzf-tab previews match Linux
brew "watch"          # used by the gpuw/nvw aliases on servers; handy for anything
brew "wget"
brew "jq"

# ====== Editor ======
brew "neovim"
brew "node"           # Copilot, Mason's pyright/prettier
brew "luarocks"
brew "tree-sitter-cli" # nvim-treesitter builds parsers with it
brew "lazygit"

# ====== Work ======
brew "openconnect"    # the institute VPN alias in private_aliases

# ====== Terminal app and fonts ======
cask "kitty"
cask "font-roboto-mono-nerd-font"
cask "font-symbols-only-nerd-font" # icon fallback, see kitty.conf symbol_map

# ====== Research stack and homelab ======
cask "tailscale-app"  # standalone Tailscale app (menu bar + CLI)
cask "zotero"
cask "obsidian"
cask "firefox"
