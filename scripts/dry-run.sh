#!/usr/bin/env bash
# scripts/dry-run.sh
# Verify that all dotfiles components are installed and configured correctly.
# Does NOT install or modify anything — just checks and reports.
#
# Usage: bash dry-run.sh

set -uo pipefail

PASS=0
FAIL=0
WARN=0

pass() { echo "  ✓ $1"; ((PASS++)); }
fail() { echo "  ✗ $1"; ((FAIL++)); }
warn() { echo "  ⚠ $1"; ((WARN++)); }

check_cmd() {
    if command -v "$1" &>/dev/null; then
        pass "$1 found: $(command -v "$1")"
    else
        fail "$1 not found"
    fi
}

check_dir() {
    if [[ -d "$1" ]]; then
        pass "$2 exists: $1"
    else
        fail "$2 missing: $1"
    fi
}

check_file() {
    if [[ -f "$1" ]]; then
        pass "$2 exists: $1"
    else
        fail "$2 missing: $1"
    fi
}

check_symlink() {
    if [[ -L "$1" ]]; then
        pass "$2 symlink: $1 → $(readlink "$1")"
    elif [[ -e "$1" ]]; then
        warn "$2 exists but is not a symlink: $1"
    else
        fail "$2 missing: $1"
    fi
}

echo "╔══════════════════════════════════════╗"
echo "║      Dotfiles Dry-Run Check          ║"
echo "╚══════════════════════════════════════╝"
echo

# ====== 1. Core tools ======
echo "=== Core Tools ==="
check_cmd git
check_cmd zsh
check_cmd curl
check_cmd stow
check_cmd nvim
check_cmd tmux
if [[ "$(uname)" == "Darwin" ]]; then
    if [[ -d /Applications/Ghostty.app ]]; then pass "Ghostty installed"; else fail "Ghostty missing (brew install --cask ghostty)"; fi
    if [[ -d /Applications/Amethyst.app ]]; then pass "Amethyst installed"; else fail "Amethyst missing (brew install --cask amethyst)"; fi
    if [[ -e "$HOME/.amethyst.yml" ]]; then fail "~/.amethyst.yml exists and hides ~/.config/amethyst/amethyst.yml"; fi
    check_cmd mise
else
    check_cmd kitty
fi
check_cmd fzf
check_cmd rg       # ripgrep
check_cmd lazygit
check_cmd btop
check_cmd tree-sitter
check_cmd zoxide
echo

# ====== 2. Language runtimes ======
echo "=== Language Runtimes ==="
check_cmd python3
check_cmd node
check_cmd cargo
check_cmd conda
if command -v mise &>/dev/null; then
    NODE_PATH_NOW="$(command -v node 2>/dev/null || true)"
    case "$NODE_PATH_NOW" in
        *mise*) pass "node comes from mise: $NODE_PATH_NOW" ;;
        "")     warn "node not found: mise install" ;;
        *)      warn "node comes from $NODE_PATH_NOW, not mise (brew uninstall node?)" ;;
    esac
    command -v ruby &>/dev/null && pass "ruby: $(ruby --version 2>/dev/null | cut -d' ' -f1-2)"
fi

if command -v conda &>/dev/null; then
    CONDA_VER=$(conda --version 2>&1)
    pass "Conda version: $CONDA_VER"
fi

if command -v python3 &>/dev/null; then
    PY_VER=$(python3 --version 2>&1)
    pass "Python version: $PY_VER"
fi
echo

# ====== 3. Package managers ======
echo "=== Package Managers ==="
if command -v brew &>/dev/null; then
    pass "Homebrew: $(brew --prefix)"
else
    warn "Homebrew not found (optional on Linux)"
fi
echo

# ====== 4. Shell setup ======
echo "=== Shell Configuration ==="
check_cmd oh-my-posh
check_dir "$HOME/.oh-my-zsh" "Oh My Zsh"
check_file "$HOME/.config/ohmyposh/custom_gruvbox.toml" "Oh My Posh config"

# The account's login shell as the system records it. $SHELL can lie: a
# ~/.bashrc that ends in `export SHELL=zsh; exec zsh` (the no-admin workaround)
# makes it say zsh while every terminal still starts bash first.
if [[ "$(uname)" == "Darwin" ]]; then
    LOGIN_SHELL=$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}')
else
    LOGIN_SHELL=$(getent passwd "$USER" | cut -d: -f7)
fi
if [[ "$(basename "${LOGIN_SHELL:-?}")" == "zsh" ]]; then
    pass "Login shell is ZSH ($LOGIN_SHELL)"
else
    fail "Login shell is ${LOGIN_SHELL:-unknown}, not zsh: chsh -s \"\$(command -v zsh)\""
fi
if grep -qE '^[^#]*exec .*zsh' "$HOME/.bashrc" 2>/dev/null; then
    warn "~/.bashrc still execs zsh (no-admin workaround): remove it once chsh is done"
fi

# Zinit
ZINIT_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"
check_dir "$ZINIT_DIR" "Zinit"

# Private aliases
check_file "$HOME/.local/bin/private_aliases" "Private aliases"
echo

# ====== 5. Stow symlinks ======
echo "=== Stow Symlinks ==="
check_symlink "$HOME/.config/nvim" "Neovim config"
if [[ "$(uname)" == "Darwin" ]]; then
    check_symlink "$HOME/.config/ghostty" "Ghostty config"
    check_symlink "$HOME/.config/amethyst" "Amethyst config"
    check_symlink "$HOME/.config/mise" "mise config"
else
    check_symlink "$HOME/.config/kitty" "Kitty config"
fi
check_symlink "$HOME/.config/ohmyposh" "Oh My Posh config"
check_symlink "$HOME/.tmux.conf" "Tmux config"
check_symlink "$HOME/.zshrc" "ZSH config"
check_symlink "$HOME/.config/zsh/files.zsh" "File naming helpers (ff, fname, namecheck)"
for d in "$HOME/.config" "$HOME/.config/zsh"; do
    if [[ -L "$d" ]]; then
        fail "$d is a symlink: apps would write into the repo (rm it, then bash scripts/stow-all.sh)"
    fi
done
echo

# ====== 6. Neovim health ======
echo "=== Neovim ==="
check_dir "$HOME/.local/share/nvim/lazy" "Lazy.nvim plugins"

if [[ -d "$HOME/.local/share/nvim/mason" ]]; then
    pass "Mason installed"
    # Check key Mason tools
    for tool in ruff pyright stylua prettier shfmt; do
        if [[ -d "$HOME/.local/share/nvim/mason/packages/$tool" ]]; then
            pass "Mason tool: $tool"
        else
            warn "Mason tool missing: $tool (will auto-install on first open)"
        fi
    done
else
    warn "Mason not yet initialized (open Neovim to trigger)"
fi
echo

# ====== 7. Fonts ======
echo "=== Fonts ==="
# fc-list on Linux; on macOS, the font files Homebrew casks put in ~/Library/Fonts.
# Listed once into a variable: `fc-list | grep -q` fails under pipefail (SIGPIPE).
if [[ "$(uname)" == "Darwin" ]]; then
    FONTS=$(ls "$HOME/Library/Fonts" /Library/Fonts 2>/dev/null || true)
else
    FONTS=$(fc-list 2>/dev/null || true)
fi
has_font() { grep -qiE "$1" <<< "$FONTS"; }
if has_font "RobotoMono.*Nerd"; then
    pass "RobotoMono Nerd Font installed"
    if has_font "RobotoMono.*Nerd.*Italic"; then
        pass "RobotoMono Nerd Font Italic variant found"
    else
        warn "RobotoMono Nerd Font Italic variant not found (comments may not render italic)"
    fi
else
    fail "RobotoMono Nerd Font not found"
fi
if has_font "Symbols.*Nerd"; then
    pass "Symbols Nerd Font installed (icon fallback in kitty.conf)"
else
    fail "Symbols Nerd Font missing: icons may show as blank boxes (rerun the installer)"
fi
echo

# ====== 8. Tmux ======
echo "=== Tmux ==="
check_dir "$HOME/.tmux/plugins/tpm" "TPM (Tmux Plugin Manager)"
check_dir "$HOME/.tmuxifier" "Tmuxifier"
echo

# ====== 9. GPU / SLURM tools ======
if [[ "$(uname)" != "Darwin" ]]; then
echo "=== GPU & SLURM (optional) ==="
if command -v nvidia-smi &>/dev/null; then
    pass "nvidia-smi available"
    GPU_INFO=$(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null | head -1)
    pass "GPU: $GPU_INFO"
else
    warn "nvidia-smi not found (no GPU or not on GPU node)"
fi

if command -v squeue &>/dev/null; then
    pass "SLURM tools available"
else
    warn "SLURM not available (expected on compute servers only)"
fi

if command -v gpustat &>/dev/null; then
    pass "gpustat installed"
else
    warn "gpustat not found (install: pip install gpustat)"
fi
echo
fi

# ====== 10. Environment variables ======
echo "=== Environment Variables ==="
for var in EDITOR HF_HOME TORCH_HOME PIP_CACHE_DIR; do
    val="${!var:-}"
    if [[ -n "$val" ]]; then
        pass "$var = $val"
    else
        warn "$var not set"
    fi
done

if [[ -n "${ANTHROPIC_API_KEY:-}" ]]; then
    pass "ANTHROPIC_API_KEY is set (for Avante/Claude)"
else
    warn "ANTHROPIC_API_KEY not set (Avante will fall back to Copilot)"
fi
echo

# ====== 11. macOS: Claude Code, Touch ID, Firefox ======
if [[ "$(uname)" == "Darwin" ]]; then
    echo "=== macOS extras ==="
    check_cmd claude
    check_file "$HOME/.claude/settings.json" "Claude Code settings (scripts/setup-claude.sh)"
    if grep -q -x '@~/.agents/AGENTS.md' "$HOME/.claude/CLAUDE.md" 2>/dev/null; then
        pass "~/.claude/CLAUDE.md imports the shared instructions"
    else
        warn "~/.claude/CLAUDE.md does not import ~/.agents/AGENTS.md (bash scripts/setup-claude.sh)"
    fi
    check_symlink "$HOME/.agents/AGENTS.md" "Shared agent instructions (scripts/setup-agents.sh)"
    check_symlink "$HOME/.claude/skills/file-naming" "file-naming skill for Claude Code"
    check_cmd rtk
    check_cmd ccusage
    if command -v rtk &>/dev/null && ! rtk gain --help &>/dev/null; then
        fail "rtk is not Rust Token Killer (another project uses the name): brew install rtk"
    fi
    if command -v opencode &>/dev/null; then
        check_symlink "$HOME/.config/opencode/AGENTS.md" "OpenCode instructions"
        check_file "$HOME/.config/opencode/opencode.jsonc" "OpenCode settings (scripts/setup-agents.sh)"
    fi
    check_file /etc/pam.d/sudo_local "Touch ID for sudo (scripts/macos-defaults.sh)"
    FF_USERJS=$(ls "$HOME/Library/Application Support/Firefox/Profiles"/*/user.js 2>/dev/null | head -n 1 || true)
    if [[ -n "$FF_USERJS" ]] && head -n 1 "$FF_USERJS" | grep -q setup-firefox; then
        pass "Firefox user.js installed"
    else
        warn "Firefox user.js not installed (open Firefox once, then scripts/setup-firefox.sh)"
    fi
    echo
fi

# ====== 12. Homelab (optional) ======
if [[ -f "$HOME/.config/homelab/env" ]]; then
    echo "=== Homelab ==="
    check_file "$HOME/.ssh/config.d/homelab" "Homelab SSH hosts"
    check_symlink "$HOME/.config/zsh/homelab-tools.zsh" "Toolbox shortcuts"
    check_symlink "$HOME/.config/zsh/homelab.zsh" "hl command"
    check_symlink "$HOME/.local/bin/studio" "studio command (scripts/setup-agents.sh)"
    check_symlink "$HOME/.agents/skills/studio" "studio skill for agents"
    for k in pi tiny tools agents; do check_file "$HOME/.ssh/${k}_ed25519" "SSH key $k"; done
    if command -v tailscale &>/dev/null || [[ -x /Applications/Tailscale.app/Contents/MacOS/Tailscale ]]; then
        pass "Tailscale installed"
    else
        warn "Tailscale not installed (needed away from home)"
    fi
    for h in pi tiny; do
        if ssh -o BatchMode=yes -o ConnectTimeout=5 "$h" true 2>/dev/null; then pass "ssh $h answers"
        else warn "ssh $h does not answer (away without Tailscale? passphrase not loaded?)"; fi
    done
    echo "  (full check: bash ~/dotfiles/scripts/setup-homelab.sh -n)"
    echo
fi

# ====== Summary ======
echo "╔══════════════════════════════════════╗"
echo "║            Summary                   ║"
echo "╠══════════════════════════════════════╣"
printf "║  ✓ Passed:  %-24s║\n" "$PASS"
printf "║  ⚠ Warnings: %-22s║\n" "$WARN"
printf "║  ✗ Failed:  %-24s║\n" "$FAIL"
echo "╚══════════════════════════════════════╝"

if [[ $FAIL -gt 0 ]]; then
    exit 1
fi
