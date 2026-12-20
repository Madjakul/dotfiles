# zsh/.zshrc
# Gruvbox-themed ZSH config — conda-first, with GPU monitoring and SLURM tools.
# Works unchanged on Ubuntu and macOS.
# Requires: Oh My Zsh, Zinit, fzf, zoxide, Oh My Posh, conda (Miniforge or Miniconda).
#
# Do not run `conda init`: this file loads conda itself (see "Conda" below), and
# `conda init` would append a block with your machine's paths into the repository.

# ====== OS detection ======
[[ "$OSTYPE" == darwin* ]] && IS_MAC=1 || IS_MAC=0

# ====== Oh My Zsh ======
export ZSH="$HOME/.oh-my-zsh"
ZSH_THEME="robbyrussell"  # overridden by Oh My Posh below
zstyle ':omz:update' mode auto
zstyle ':omz:update' frequency 30
plugins=(git)
source $ZSH/oh-my-zsh.sh

# ====== Editor ======
export EDITOR="nvim"
export VISUAL="nvim"

# ====== PATH ======
# Local binaries
export PATH="$HOME/.local/bin:$PATH"

# Rust
[[ -f "$HOME/.cargo/env" ]] && . "$HOME/.cargo/env"

# Tmuxifier
export PATH="$HOME/.tmuxifier/bin:$PATH"

# Homebrew (prepended last, so brew's tools win over older copies elsewhere)
if [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]]; then
    eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
elif [[ -x /opt/homebrew/bin/brew ]]; then        # macOS, Apple Silicon
    eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then           # macOS, Intel
    eval "$(/usr/local/bin/brew shellenv)"
fi

# ====== Zinit Plugin Manager ======
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [[ ! -d $ZINIT_HOME ]]; then
    mkdir -p "$(dirname $ZINIT_HOME)"
    git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

# Syntax highlighting, completions, autosuggestions
zinit light zsh-users/zsh-syntax-highlighting
zinit light zsh-users/zsh-completions
autoload -U compinit && compinit
zinit light zsh-users/zsh-autosuggestions
zinit light Aloxaf/fzf-tab

# OMZ snippets
zinit snippet OMZP::git
zinit snippet OMZP::sudo
zinit snippet OMZP::command-not-found
zinit cdreplay -q

# Key bindings
bindkey -e
bindkey "^p" history-search-backward
bindkey "^n" history-search-forward

# ====== History ======
HISTSIZE=10000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory sharehistory hist_ignore_space
setopt hist_ignore_all_dups hist_save_no_dups hist_find_no_dups

# ====== ls: GNU flavour everywhere ======
# macOS ships BSD ls (different flags, no LS_COLORS). With coreutils from the
# Brewfile, `gls` is GNU ls, so colors and previews look the same as on Linux.
if (( IS_MAC )) && command -v gls &>/dev/null; then
    _LS=gls
elif (( IS_MAC )); then
    _LS=ls; export CLICOLOR=1
else
    _LS=ls
fi
command -v dircolors &>/dev/null && eval "$(dircolors -b)"
command -v gdircolors &>/dev/null && eval "$(gdircolors -b)"

# ====== Completion Styling ======
zstyle ":completion:*" matcher-list "m:{a-zA-Z}={A-Za-z}"
zstyle ":completion:*" list-colors "${(s.:.)LS_COLORS}"
zstyle ":completion:*" menu no
# \$realpath must reach fzf-tab unexpanded: it is filled in for each candidate
zstyle ":fzf-tab:complete:cd:*" fzf-preview "$_LS --color \$realpath"
zstyle ":fzf-tab:__complete:__zoxide_z:*" fzf-preview "$_LS --color \$realpath"

# ====== Conda ======
# Finds conda wherever the installers put it, on any machine and any username.
for _conda_root in "$HOME/miniforge3" "$HOME/miniconda3" "$HOME/anaconda3"; do
    if [[ -x "$_conda_root/bin/conda" ]]; then
        if _conda_hook="$("$_conda_root/bin/conda" shell.zsh hook 2>/dev/null)"; then
            eval "$_conda_hook"
        elif [[ -f "$_conda_root/etc/profile.d/conda.sh" ]]; then
            . "$_conda_root/etc/profile.d/conda.sh"
        else
            export PATH="$_conda_root/bin:$PATH"
        fi
        break
    fi
done
unset _conda_root _conda_hook

# ====== Language runtimes: mise ======
# Node, Ruby, Go... in the version each project asks for (mise.toml, .nvmrc,
# .ruby-version), switched on `cd`. Defaults: ~/.config/mise/config.toml.
# Python stays with conda (above); Rust with rustup (~/.cargo/env).
command -v mise &>/dev/null && eval "$(mise activate zsh)"

# ====== Shell Integrations ======
# Oh My Posh prompt (Gruvbox Material themed)
eval "$(oh-my-posh init zsh --config $HOME/.config/ohmyposh/custom_gruvbox.toml)"

# Tmuxifier
eval "$(tmuxifier init -)"

# fzf key bindings and completion
eval "$(fzf --zsh)"

# Zoxide (replaces cd)
eval "$(zoxide init --cmd cd zsh)"

# ====== Aliases ======
# Private aliases (SSH connections, tokens, etc.)
[[ -f ~/.local/bin/private_aliases ]] && . ~/.local/bin/private_aliases

# Navigation
alias ls="$_LS --color=auto"
alias ll="$_LS -alF --color=auto"
alias la="$_LS -A --color=auto"
alias l="$_LS -CF --color=auto"
alias e="exit"
alias c="clear"

# Editor
alias v="nvim"
alias vim="nvim"

# Shell config
alias reload-zsh="source ~/.zshrc"
alias edit-zsh="nvim ~/.zshrc"

# System monitoring (btop replaces htop)
alias htop="btop"

# Terminal update: Ghostty updates itself on the Mac; kitty on Linux
(( IS_MAC )) || alias update-kitty="curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin"

# ====== Conda Helpers ======
# Quick environment creation for ML projects
alias cenv="conda create -n"
alias cact="conda activate"
alias cdact="conda deactivate"
alias cenvs="conda env list"
alias crm="conda env remove -n"

# ====== GPU Monitoring ======
# gpustat: lightweight GPU usage (install: pip install gpustat)
alias gpu="gpustat --color --show-pid"
alias gpuw="watch -n 1 gpustat --color"

# nvidia-smi shortcuts
alias nv="nvidia-smi"
alias nvw="watch -n 1 nvidia-smi"

# ====== SLURM Helpers ======
# Common SLURM commands with better defaults
alias sq="squeue -u $USER --format='%.10i %.20j %.8T %.10M %.6D %.4C %.10m %R'"
alias si="sinfo -N -l"
alias sc="scancel"
alias sca="scancel -u $USER"  # cancel all my jobs

# Interactive SLURM session (4h, 1 GPU, adjust as needed)
alias sgpu="srun --gres=gpu:1 --time=4:00:00 --pty bash"
alias sgpu2="srun --gres=gpu:2 --time=4:00:00 --pty bash"

# SLURM job stats
alias sacct-me="sacct -u $USER --format=JobID,JobName,Partition,State,ExitCode,Elapsed,MaxRSS,MaxVMSize"

# ====== SSHFS Helpers ======
# Mount a remote project directory. On macOS this needs FUSE-T and its sshfs
# (new-config.md, "Cluster projects"); mount under ~/mnt, never ~/Documents.
sshfs-mount() {
    local remote="$1"  # e.g., user@server:/path/to/project
    local local_dir="$2"  # e.g., ~/mnt/ProjectName
    mkdir -p "$local_dir"
    local extra=()
    # Name the volume in Finder. FUSE-T serves the mount as a local network
    # volume, so DSDontWriteNetworkStores (macos-defaults.sh) keeps .DS_Store off it.
    (( IS_MAC )) && extra=(-o "volname=${local_dir:t}")
    sshfs "$remote" "$local_dir" \
        -o reconnect,ServerAliveInterval=15,ServerAliveCountMax=3 \
        -o cache=yes,kernel_cache,compression=no "${extra[@]}" \
        && echo "Mounted $remote → $local_dir"
}

# Unmount a local SSHFS mount
sshfs-umount() {
    if (( IS_MAC )); then
        umount "$1" 2>/dev/null || diskutil unmount force "$1"
    else
        fusermount -u "$1" 2>/dev/null || umount "$1"
    fi
    echo "Unmounted $1"
}

# ====== Python: conda envs only ======
# Python adds ~/.local/lib/pythonX.Y/site-packages (filled by `pip install --user`)
# to EVERY interpreter of version X.Y, conda envs included: a py3.10 env would
# silently import whatever was once installed there. Turn that directory off.
export PYTHONNOUSERSITE=1

# ====== Cache Directories ======
# HuggingFace, PyTorch, and pip caches (local machine defaults)
export HF_HOME="${HF_HOME:-$HOME/.cache/huggingface}"
export TORCH_HOME="${TORCH_HOME:-$HOME/.cache/torch}"
export PIP_CACHE_DIR="${PIP_CACHE_DIR:-$HOME/.cache/pip}"

# ====== Boot Cleanup (Ubuntu) ======
# Run before apt upgrades when /boot fills up
(( IS_MAC )) || alias boot-cleanup="sudo bash $HOME/dotfiles/scripts/boot-cleanup.sh"

# ====== Files: one naming rule ======
# ff (find), fname (rename), namecheck, adminsync: new-config.md, section 9.
[[ -r ~/.config/zsh/files.zsh ]] && source ~/.config/zsh/files.zsh

# ====== Agents ======
# aiproj TOPIC: a folder in ~/ai shared by every model (new-config.md, section 11).
alias aiproj='bash "${DOTFILES:-$HOME/dotfiles}/scripts/aiproj.sh"'
# ocode [--add-dir DIR]...: OpenCode in a ~/ai project, with other folders open too.
alias ocode='bash "${DOTFILES:-$HOME/dotfiles}/scripts/ocode.sh"'

# ====== Homelab ======
# Toolbox shortcuts (scrub, meta, tint, shrink, ocr, toolson) and `hl`.
# Both only need the SSH hosts that scripts/setup-homelab.sh writes.
for _f in ~/.config/zsh/homelab-tools.zsh ~/.config/zsh/homelab.zsh; do
    [[ -r $_f ]] && source $_f
done
unset _f

# ====== PATH Sanity ======
# Nested shells (tmux panes, editor terminals) re-run this file and re-prepend
# brew and ~/.local/bin above an already-active conda env, so pip/python3 stop
# pointing into the env. Keep the active env first and dedupe PATH.
if [[ -n "$CONDA_PREFIX" ]]; then
    path=("$CONDA_PREFIX/bin" ${(@)path:#$CONDA_PREFIX/bin})
fi
typeset -U path
