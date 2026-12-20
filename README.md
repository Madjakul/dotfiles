# Dotfiles

Gruvbox Material-themed development environment for NLP research. Built around Neovim + Tmux + ZSH on Ubuntu and macOS, with first-class support for SSHFS-mounted projects on SLURM compute servers. On macOS it adds Ghostty, Amethyst tiling, mise for language runtimes, a hardened Firefox and Claude Code settings.

## Quick Install

**Ubuntu:**

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/Madjakul/dotfiles/main/install.ubuntu.sh)
```

**macOS:**

```sh
bash <(curl -fsSL https://raw.githubusercontent.com/Madjakul/dotfiles/main/install.macos.sh)
```

**Clean wipe first** (removes all configs and caches):

```sh
bash scripts/wipe.sh
```

**Verify installation:**

```sh
bash scripts/dry-run.sh
```

**Connect to the homelab** (Pi + Tiny, Tailscale, toolbox, `hl`):

```sh
bash scripts/setup-homelab.sh
```

**New machine?** [`new-config.md`](./new-config.md) walks through everything: keyboard, workspaces, browsers, files, languages, agents in the terminal (Claude Code, OpenCode), the homelab, security, and every shortcut on one page.

## Manual Installation

Install prerequisites: [git](https://git-scm.com/), [brew](https://brew.sh/), [stow](https://formulae.brew.sh/formula/stow), [Oh My Zsh](https://ohmyz.sh/). On macOS, `brew bundle --file Brewfile` installs everything else.

Link every module (files in the way are moved to `~/.dotfiles-backup/`, never deleted):

```sh
bash scripts/stow-all.sh        # or: bash scripts/stow-all.sh -n   to preview
```

Never run `conda init`: `.zshrc` finds conda by itself, and `conda init` would write your machine's paths into the repository.

## What's Included

### [Ghostty](https://ghostty.org) (macOS)

Native macOS terminal with the same Gruvbox Material palette (soft background), RobotoMono Nerd Font, a drop-down terminal on <kbd>Ctrl</kbd>+<kbd>Option</kbd>+<kbd>T</kbd>, and the left Option key as Alt (the right one keeps typing AZERTY symbols). <kbd>Cmd</kbd>+<kbd>T</kbd> opens tabs as in a browser; sessions that must survive are left to tmux.

**Config:** [`.config/ghostty/`](./ghostty/.config/ghostty/)

### [Amethyst](https://github.com/ianyh/Amethyst) (macOS)

Automatic tiling on macOS's own desktops: one window fills the screen, two sit side by side, three put one on the left and two stacked on the right, with a gap between them. Each screen keeps its own layout (Tall or Fullscreen). All shortcuts contain <kbd>Ctrl</kbd>, so they never swallow an AZERTY character; the table is at the top of the file, and the five desktops (Home, Music, Write, Code, Accounts) are set up in `new-config.md`.

**Config:** [`.config/amethyst/amethyst.yml`](./amethyst/.config/amethyst/amethyst.yml)

### [mise](https://mise.jdx.dev)

Node, Ruby, Go and friends in the version each project asks for (`mise.toml`, `.nvmrc`, `.ruby-version`), switched on `cd`, like conda for Python. Python stays with conda and Rust with rustup.

**Config:** [`.config/mise/config.toml`](./mise/.config/mise/config.toml)

### [Kitty Terminal](https://sw.kovidgoyal.net/kitty/binary/) (Ubuntu)

Gruvbox Material-themed terminal emulator with RobotoMono Nerd Font (including proper italic support for code comments) and a powerline-style tab bar. Icons are mapped to the always-latest Symbols Nerd Font, so they render whatever the text font's version. Per-OS settings live in `macos.conf` / `linux.conf`.

**Config:** [`.config/kitty/`](./kitty/.config/kitty/)

### [Oh My Posh](https://ohmyposh.dev/)

Gruvbox Material-colored prompt with Git status, Python/Conda environment detection, Rust version, and execution time for long commands.

**Config:** [`.config/ohmyposh/`](./ohmyposh/.config/ohmyposh/)

### [Tmux](https://github.com/tmux/tmux)

True-color Gruvbox-themed tmux with vim-tmux-navigator, session persistence (resurrect + continuum), and tmuxifier layouts for SSHFS project sessions.

**Requires:** [TPM](https://github.com/tmux-plugins/tpm), [Tmuxifier](https://github.com/jimeh/tmuxifier)

**Config:** [`.tmux.conf`](./tmux/.tmux.conf)

### [Neovim](https://neovim.io/)

Full IDE experience optimized for Python/ML research over SSHFS.

**Key features:**

- **Theme:** [sainnhe/gruvbox-material](https://github.com/sainnhe/gruvbox-material) with "material" (pale) foreground — no manual palette hacks needed
- **AI:** Claude via [Avante](https://github.com/yetone/avante.nvim) for chat/edit (<kbd>Leader</kbd><kbd>a</kbd><kbd>a</kbd>), Copilot for inline completions
- **Formatting:** [Ruff](https://github.com/astral-sh/ruff) replaces Black + isort + docformatter (10-100x faster, Black-compatible style)
- **Linting:** Ruff LSP for Python (replaces flake8/pylint)
- **SSHFS performance:** filesystem watchers disabled, aggressive ignore patterns for `checkpoints/`, `wandb/`, `logs/`, `__pycache__/`, model files (`.pt`, `.ckpt`, `.safetensors`), large-file guard on treesitter
- **LSPs:** Pyright (type checking) + Ruff (linting/formatting) + clangd + rust-analyzer + bashls + yamlls + jsonls + lua_ls + dockerls
- **Treesitter:** trimmed to actually-used languages (Python, Lua, Bash, C/C++, Rust, YAML, Markdown, Docker, Git); others auto-install on demand

**Keybindings:**

| Key | Action |
|-----|--------|
| <kbd>Leader</kbd><kbd>a</kbd><kbd>a</kbd> | Toggle Avante AI chat |
| <kbd>Leader</kbd><kbd>a</kbd><kbd>e</kbd> | Edit selection with AI |
| <kbd>Leader</kbd><kbd>m</kbd><kbd>p</kbd> | Format file/selection |
| <kbd>Leader</kbd><kbd>c</kbd><kbd>p</kbd><kbd>d</kbd> / <kbd>e</kbd> | Disable/Enable Copilot |
| <kbd>Leader</kbd><kbd>b</kbd><kbd>t</kbd> | Toggle breakpoint |
| <kbd>Leader</kbd><kbd>b</kbd><kbd>c</kbd> | Continue debugging |
| <kbd>Tab</kbd> | Accept completion |

**Requires:** [Node.js](https://nodejs.org/), [Rust](https://www.rust-lang.org/), [LazyGit](https://github.com/jesseduffield/lazygit), Copilot subscription (optional), `ANTHROPIC_API_KEY` for Claude

**Config:** [`.config/nvim/`](./nvim/.config/nvim/)

### Homelab

`scripts/setup-homelab.sh` connects a laptop to the Pi and the Tiny: SSH hosts `pi`, `tiny`, `tools`, `tools-tiny`, `agents-tiny` (and `pi-ts`/`tiny-ts` through Tailscale), key checks, Tailscale and DNS checks, and your terminal's description (Ghostty or kitty) on both servers, so that pasted blocks arrive whole. The repository holds no address or domain: those live in `~/.config/homelab/env` (template: [`scripts/homelab.env.example`](./scripts/homelab.env.example)). Fill them in once; after a change, run the script again and the SSH hosts follow. It also links:

- `~/.config/zsh/homelab-tools.zsh`: the toolbox shortcuts `scrub`, `meta`, `tint`, `shrink`, `ocr`, `toolson`
- `~/.config/zsh/homelab.zsh`: `hl ps|logs|timers|failed|disk|kuma|bundle|values`, a look at both servers

With `OBSIDIAN_VAULT` set, Neovim also loads obsidian.nvim (<kbd>Leader</kbd><kbd>o</kbd><kbd>o</kbd> open, <kbd>o</kbd><kbd>s</kbd> search, <kbd>o</kbd><kbd>n</kbd> new, <kbd>o</kbd><kbd>t</kbd> today, <kbd>o</kbd><kbd>b</kbd> backlinks).

### [ZSH](https://www.zsh.org/)

Zinit-managed plugins (syntax highlighting, autosuggestions, fzf-tab) with conda-first workflow. Includes helpers for SSHFS mounting, GPU monitoring (`gpustat`, `nvidia-smi`), and SLURM job management (`sq`, `sgpu`, `sacct-me`).

`~/.config/zsh/files.zsh` applies one file-naming rule (`DATE_issuer_type_subject.ext`, see [`new-config.md`](./new-config.md), section 9): `ff` finds a file by words in its path, `fname` renames to the rule, `namecheck` lists names that break it, `adminsync` copies `~/Documents/40-admin` into the Cryptomator vault. The document types are one list shared with the agents: [`agents/skills/file-naming/types.txt`](./agents/skills/file-naming/types.txt).

**Requires:** [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [Miniconda](https://docs.conda.io/en/latest/miniconda.html)

**Config:** [`.zshrc`](./zsh/.zshrc)

## Scripts

| Script | Description |
|--------|-------------|
| `scripts/stow-all.sh` | Link the dotfiles into `$HOME`, backing up files in the way |
| `scripts/macos-defaults.sh` | macOS settings, one commented line each; firewall and Touch ID for `sudo` (`-n` to preview) |
| `scripts/setup-firefox.sh` | Copy `firefox/user.js` (hardened, low-friction) into your Firefox profile |
| `scripts/setup-keyboard-remap.sh` | macOS: PC keyboards get Caps Lock ⇄ Control and left Alt ⇄ Windows, AltGr untouched (login agent running `keyboard-remap.sh`) |
| `scripts/setup-claude.sh` | Claude Code's `~/.claude/settings.json` and `CLAUDE.md` from `claude/` (merged; your own edits are never overwritten) |
| `scripts/setup-agents.sh` | One set of instructions (`agents/AGENTS.md`) and skills (`agents/skills/`, plus your private repository) for Claude Code, OpenCode and Codex (`-n` to preview) |
| `scripts/setup-openrouter.sh` | Opens one `~/ai/<topic>` folder to the OpenRouter research agents (lead, scout, critic), and installs the SearXNG, local-address and Tiny plugins (`doc_read`, `python_run`, `studio_run` run on the Tiny); every other folder stays closed (`-n` to preview) |
| `scripts/ocode.sh` (alias `ocode`) | OpenCode in a `~/ai` project, plus other folders to read and write: `ocode --add-dir ~/ai/other` (like `claude --add-dir`). Opens the project to OpenRouter if needed |
| `scripts/studio.py` (command `studio`) | Agents make decks, spreadsheets, documents, PDFs, web pages and 3D models on the Tiny, in a throwaway container: `studio -i data.csv build.py` brings the results to `outputs/` (skill: `agents/skills/studio`) |
| `scripts/setup-rtk.sh` | rtk (shorter command output for agents): telemetry off, short recall store, hooks for Claude Code and OpenCode, pinned in Homebrew |
| `scripts/aiproj.sh` | `aiproj TOPIC`: a project folder in `~/ai` with shared memory, used the same way by every model |
| `scripts/new-device-keys.sh` | Give a new laptop its own homelab SSH keys |
| `scripts/authorize-device.sh` | On a laptop the servers accept: authorize a new laptop's keys on the Pi and the Tiny |
| `scripts/setup-homelab.sh` | SSH hosts, keys, terminal descriptions, Tailscale and DNS checks for the homelab (values in `~/.config/homelab/env`) |
| `scripts/boot-cleanup.sh` | Purge old kernels from `/boot` (run before `apt upgrade` when it fills up) |
| `scripts/setup-slurm.sh` | Bootstrap a SLURM server with Miniconda, cache dirs, and CLI tools |
| `scripts/wipe.sh` | Clean wipe all configs, caches, and installations |
| `scripts/dry-run.sh` | Verify everything is installed correctly |

## Package Source Strategy

| Source | What | Why |
|--------|------|-----|
| **apt** (Ubuntu) | Build tools, sshfs, rofi, btop, ripgrep | System-level, stable |
| **brew** | Ubuntu: Neovim, node, fzf, lazygit, tmux. macOS: tools and apps, listed in [`Brewfile`](./Brewfile) | Up-to-date versions; three third-party items, trusted by name |
| **conda** (Miniforge) | Python itself, envs, ML packages | Isolated environments, clean system |
| **mise** (macOS) | Node, Ruby, Go: per-project versions | No runtime installed system-wide |
| **curl** | Kitty and fonts (Ubuntu), Rust, Oh My Zsh, Claude Code | Official install methods |

## SLURM Server Setup

On a new compute server, run:

```sh
bash scripts/setup-slurm.sh
```

This installs Miniconda to your work directory, sets up HuggingFace/PyTorch/Ray cache dirs, and creates a `cli` environment with `ipython`, `gpustat`, and `huggingface_hub`.

## Acknowledgements

Built on top of:

- [Josean's dotfiles](https://github.com/josean-dev/dev-environment-files)
- [Typecraft's dotfiles](https://github.com/typecraft-dev/dotfiles)
- [Dreams of Autonomy](https://www.youtube.com/@dreamsofautonomy) — ZSH and Oh My Posh tutorials
