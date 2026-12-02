# How I work (global instructions for Claude Code)

Installed as ~/.claude/CLAUDE.md by dotfiles/scripts/setup-claude.sh. Claude reads it
at the start of every session, in every project. Keep it short: it costs context.

## Me
- PhD candidate in NLP. Python and deep learning daily; Neovim, tmux, zsh; I work on
  SLURM clusters over SSH and SSHFS, and run a homelab (Raspberry Pi 5 and a Lenovo Tiny,
  Debian 13, Docker Compose, Caddy, Tailscale).
- Python environments come from conda (one env per project); Node and Ruby from mise;
  Rust from rustup. Never `pip install --user`, `sudo pip`, or `conda init`.

## How to answer
- Rigor over speed. Say when something is unverified instead of guessing.
- Equations in LaTeX.
- Commands: say which machine each block runs on, one machine per block, and what I
  should see when it worked.
- Explain jargon in one plain sentence the first time.

## Never
- Read or print private keys, tokens, `.env` files, `~/.local/bin/private_aliases`.
- Paste key material into a command: build `authorized_keys` lines from `.pub` files.
- Send unpublished papers, reviews, or anything from my employer to any model or tool.
