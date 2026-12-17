# Brewfile: everything the macOS workspace needs, in one declarative list.
#
#   brew bundle --file ~/dotfiles/Brewfile            install what is missing
#   brew bundle check --file ~/dotfiles/Brewfile      is anything missing?
#   brew bundle cleanup --file ~/dotfiles/Brewfile    list what is installed but NOT listed here
#
# Runtimes are deliberately absent: Python comes from conda (Miniforge), Rust from
# rustup, Node and Ruby from mise (mise/.config/mise/config.toml). Homebrew holds
# tools and apps only, so `brew upgrade` can never break a project.
#
# Homebrew 6 runs code from a third-party tap only once you trust it. Three items
# below come from such taps; install.macos.sh trusts exactly those three, by name
# (`brew trust --cask OWNER/TAP/NAME`), before running this file.
# Optional apps live in Brewfile.extras.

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
brew "mise"           # Node, Ruby, Go... per project, like conda for Python
brew "pam-reattach"   # Touch ID for sudo inside tmux (scripts/macos-defaults.sh)

# ====== Editor ======
brew "neovim"
brew "luarocks"
brew "tree-sitter-cli" # nvim-treesitter builds parsers with it
brew "lazygit"
brew "shellcheck"     # checks the shell scripts of scripts/ (bash 3.2 on macOS)
# Node for Copilot and Mason comes from mise (node = "lts"), not from here.

# ====== Work ======
brew "openconnect"    # the institute VPN alias in private_aliases

# ====== Terminal, windows, fonts ======
cask "ghostty"        # the Mac terminal (kitty stays on Ubuntu)
cask "amethyst"         # automatic tiling on macOS desktops (updates itself)
cask "alt-tab"          # Cmd-Tab that lists windows, current desktop only (updates itself)
cask "font-roboto-mono-nerd-font"
cask "font-symbols-only-nerd-font" # icon fallback for kitty and other apps

# ====== Browsers ======
# Safari is built in: mail, calendar, banking, anything that needs your accounts.
cask "firefox"        # research and everyday browsing, hardened by scripts/setup-firefox.sh
cask "helium-browser" # Chromium without Google, uBlock Origin built in, updates itself:
                      # YouTube, and the sites that only work in Chrome

# ====== Research stack and homelab ======
cask "tailscale-app"  # standalone Tailscale app (menu bar + CLI)
cask "zotero"
cask "obsidian"

# ====== Everyday ======
cask "proton-pass"    # passwords, passkeys, TOTP codes, and a copy of your SSH keys
cask "cryptomator"    # encrypted vault on the personal SSD, readable on Linux and Windows too
cask "spotify"

# ====== Agents ======
# Claude Code comes from Anthropic's installer (it updates itself), not from here.
brew "opencode"       # terminal agent for every non-Claude model, through OpenRouter (new-config.md, section 11)
brew "rtk"            # shortens the output of the shell commands agents run; set up by scripts/setup-rtk.sh
brew "ccusage"        # Claude Code's token use per day and per session, from the local transcripts

# ====== Cluster mounts (sshfs) ======
# FUSE-T: FUSE without a kernel extension, so no trip to Recovery mode.
# Free for non-commercial use (its licence); third-party tap, trusted by name.
cask "macos-fuse-t/homebrew-cask/fuse-t"
cask "macos-fuse-t/homebrew-cask/fuse-t-sshfs"
