# How I work (for every coding agent)

Linked as ~/.agents/AGENTS.md by dotfiles/scripts/setup-agents.sh and read by Claude Code,
Codex and OpenCode at the start of every session, in every project. It is sent with every
request: keep it short.

## Me
- PhD candidate in NLP. Python and deep learning daily; Neovim, tmux, zsh; I work on
  SLURM clusters over SSH and SSHFS, and run a homelab (a Raspberry Pi and a small PC,
  Debian, Docker Compose, Caddy, Tailscale).
- Python environments come from conda (one env per project); Node and Ruby from mise;
  Rust from rustup; command-line tools from Homebrew. Never `pip install --user`,
  `sudo pip`, `npm install -g` or `conda init`, and never install into conda `base`.

## How to answer
- Rigor over speed. Verify product facts in their documentation or source; say plainly
  what you did not verify or could not test.
- Equations in LaTeX.
- Commands: say which machine each block runs on, one machine per block, and what I
  should see when it worked. No `#` comments inside blocks I will paste.
- Explain jargon in one plain sentence the first time.

## Files
- Name and file documents with the file-naming skill: `DATE_issuer_type_subject.ext`,
  types from its list. Propose renames before making them.
- Never open files under `~/Documents/40-admin/`, except in a folder of it that I gave you
  for this session with `ocode --add-dir`.

## Making files (decks, spreadsheets, documents, PDFs, web pages, 3D)
- They are made on my home server, the Tiny, never with tools installed here: load the `studio`
  skill, then run `studio` (OpenCode: the tool `studio_run`). It runs your script in a throwaway
  container, brings the files to `outputs/` and leaves nothing there. Look at the previews first.

## Project folders
- A project's `AGENTS.md` says what it is about. Propose changes to it; do not make them.
- If `memory/MEMORY.md` exists, read it before anything else. Record each durable decision
  in `memory/decisions.md` as one line: `YYYY-MM-DD (model name): decision`. Keep
  `memory/MEMORY.md` a short index of what is where.
- Write no secret (key, token, password) into any file of the project.

## Never
- Read or print private keys, tokens, `.env` files, `~/.local/bin/private_aliases`,
  `~/.config/homelab/env`.
- Paste key material into a command: build `authorized_keys` lines from `.pub` files.
- Send unpublished papers, reviews, or anything from my employer to any model or tool.
