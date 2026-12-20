#!/usr/bin/python3 -I
"""studio: make files (decks, spreadsheets, documents, PDFs, web pages, 3D) on the Tiny.

  studio build.py                          run build.py there; its out/ lands in ./outputs
  studio -i data.csv -i logo.png build.py  send files with it: in/data.csv, in/logo.png
  studio -o ~/ai/care/outputs build.py     put the results there instead
  studio --force build.py                  replace files of the same name (default: add _v02)
  studio - --lang sh < commands            the script on stdin (py, mjs or sh)

The script runs in a fresh container with no network (agents skill: studio), reads in/ and
writes out/. Files in out/preview/ are pictures to look at: they go to a temporary folder, not to
your results. The Tiny deletes the job as soon as the results are sent back.
Exit code: 0, 1 if the script failed (only previews are kept), 2 if the job could not run.

Linked as ~/.local/bin/studio by scripts/setup-agents.sh. Needs the SSH host agents-tiny
(scripts/setup-homelab.sh). Written for the Python 3.9 that ships with macOS: no packages.
"""
import argparse
import io
import os
import re
import shutil
import signal
import subprocess
import sys
import tarfile
import tempfile
import time
from pathlib import Path

HOST = "agents-tiny"
MAIN = {"py": "main.py", "mjs": "main.mjs", "js": "main.mjs", "sh": "main.sh"}
MAX_IN = 95 * 1024 * 1024
HOME = Path.home().resolve()
# Places agents may not read (claude/settings.json, agents/opencode.jsonc) or write.
PRIVATE = [".ssh", ".gnupg", ".aws", ".config/homelab", ".config/gh", ".local/bin", ".local/share/opencode",
           ".git-credentials", ".netrc", ".claude", ".claude.json", "Library", "Documents/40-admin"]
AGENT_FILES = {"agents.md", "claude.md", "claude.local.md", "opencode.json", "opencode.jsonc"}


def die(msg, code=2):
    sys.stderr.write(f"studio: {msg}\n")
    sys.exit(code)


def check_private(path):
    """Refuses a private place, a folder that holds one, and .env files. Takes a resolved path."""
    low = str(path).lower() + "/"                    # the Mac's disk ignores case
    for p in PRIVATE:
        s = str(HOME / p).lower() + "/"
        if low.startswith(s) or s.startswith(low):
            die(f"{path} is, or holds, a private place ({p})")
    if re.search(r"/\.env(\.[^/]*)?/$", low) or low.endswith(".env/"):
        die(f"{path}: .env files are never sent")


def collect(inputs):
    """{name in the job: file}. Hidden files and links inside a folder are skipped."""
    files = {}

    def add(name, f):
        if name in files:
            die(f"two inputs are called {name}")
        files[name] = f

    for raw in inputs:
        p = Path(raw).expanduser()
        if not p.exists():
            die(f"no such file: {raw}")
        real = p.resolve()
        check_private(real)
        if real.is_file():
            add(f"in/{p.name}", real)
            continue
        for root, dirs, names in os.walk(real):
            dirs[:] = sorted(d for d in dirs if not d.startswith(".") and d != "node_modules")
            for n in sorted(names):
                f = Path(root) / n
                if n.startswith(".") or n.endswith(".env") or f.is_symlink() or not f.is_file():
                    continue
                add(f"in/{real.name}/{f.relative_to(real)}", f)
    total = sum(f.stat().st_size for f in files.values())
    if total > MAX_IN:
        die(f"the files weigh {total >> 20} MB, more than {MAX_IN >> 20} MB")
    return files


def pack(main, script, files):
    buf = io.BytesIO()
    with tarfile.open(fileobj=buf, mode="w", format=tarfile.USTAR_FORMAT) as t:
        def put(name, data):
            info = tarfile.TarInfo(name)             # no user name, date or path of this computer
            info.size, info.mode = len(data), 0o644
            t.addfile(info, io.BytesIO(data))
        put(main, script)
        for name, f in files.items():
            try:
                put(name, f.read_bytes())
            except ValueError:
                die(f"the name is too long: {name}")
    return buf.getvalue()


def safe_name(name):
    """The path under out/, or None for anything that has no business there."""
    parts = name.split("/")
    if parts[0] != "out" or len(parts) < 2 or re.search(r"[\x00-\x1f\x7f\\]", name):
        return None
    if any(p in ("", "..") or p.startswith(".") for p in parts[1:]) or parts[-1].lower() in AGENT_FILES:
        return None
    return parts[1:]


def write(base, parts, data, force):
    """Writes one file under base, never through a link, never over a file unless --force."""
    target = base.joinpath(*parts)
    target.parent.mkdir(parents=True, exist_ok=True)
    if base != target.parent.resolve() and base not in target.parent.resolve().parents:
        die(f"{target.parent} is a link out of {base}")
    if force and target.is_file() and not target.is_symlink():
        target.unlink()
    n, stem = 2, re.sub(r"_v\d\d$", "", target.stem)
    while True:
        try:
            fd = os.open(target, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o644)
            break
        except FileExistsError:
            target = target.with_name(f"{stem}_v{n:02d}{target.suffix}")
            n += 1
    with os.fdopen(fd, "wb") as f:
        f.write(data)
    return target


def previews():
    """A fresh folder for pictures; the folders of earlier days go."""
    tmp = Path(tempfile.gettempdir()).resolve()
    for old in tmp.glob("studio-preview-*"):
        if old.is_dir() and not old.is_symlink() and time.time() - old.stat().st_mtime > 86400:
            shutil.rmtree(old, ignore_errors=True)
    return Path(tempfile.mkdtemp(prefix="studio-preview-", dir=tmp))


def main():
    p = argparse.ArgumentParser(prog="studio", usage="studio [-i FILE]... [-o DIR] [--force] SCRIPT",
                                description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument("script", help="a .py, .mjs or .sh file, or - for stdin with --lang")
    p.add_argument("-i", "--input", action="append", default=[], help="a file or folder to send")
    p.add_argument("-o", "--output", help="where the results go (default: ./outputs, if it exists)")
    p.add_argument("--lang", choices=sorted(MAIN))
    p.add_argument("--force", action="store_true", help="replace files of the same name")
    a = p.parse_args()

    out = Path(a.output).expanduser() if a.output else Path("outputs")
    if not a.output and not out.is_dir():
        die("there is no outputs/ folder here: say where the results go with -o DIR")
    if not out.is_dir():
        die(f"no such folder: {out}")
    out = out.resolve()
    if out != HOME:
        check_private(out)
    if any(part in (".git", ".claude", ".opencode") for part in out.parts):
        die(f"{out}: not a place for results")

    if a.script == "-":
        lang, script = a.lang, sys.stdin.buffer.read()
    else:
        f = Path(a.script).expanduser()
        if not f.is_file():
            die(f"no such script: {a.script}")
        check_private(f.resolve())
        lang, script = a.lang or f.suffix[1:], f.read_bytes()
    if lang not in MAIN:
        die("the script must end in .py, .mjs or .sh, or give --lang")

    # Stopped by its agent: subprocess.run then kills ssh, and the Tiny stops the job.
    for s in (signal.SIGTERM, signal.SIGHUP):
        signal.signal(s, lambda *_: sys.exit(2))
    job = pack(MAIN[lang], script, collect(a.input))
    ssh = subprocess.run(["ssh", "-T", "-o", "BatchMode=yes", "-o", "ConnectTimeout=15", "-o", "ServerAliveInterval=30",
                          HOST, "studio"], input=job, stdout=subprocess.PIPE)
    if ssh.returncode == 255:
        die("the Tiny cannot be reached (home network or Tailscale on? `ssh agents-tiny help` to test)")
    if ssh.returncode != 0:
        sys.exit(2)                                  # the Tiny's `error: ...` line is already on stderr

    log, results, pictures, refused = "", [], [], []
    try:
        with tarfile.open(fileobj=io.BytesIO(ssh.stdout)) as t:
            for m in t:
                if m.name == "log.txt" and m.isreg():
                    log = t.extractfile(m).read().decode("utf-8", "replace")
                    continue
                parts = safe_name(m.name) if m.isreg() else None
                if parts is None:
                    refused.append(m.name)
                elif parts[0] == "preview" and len(parts) > 1:
                    pictures.append((parts[1:], t.extractfile(m).read()))
                else:
                    results.append((parts, t.extractfile(m).read()))
    except tarfile.TarError as e:
        die(f"the Tiny sent back something unreadable ({e})")

    ok = log.startswith("exit code: 0 ")
    print(re.sub(r"[\x00-\x08\x0b-\x1f\x7f]", "", log).rstrip())
    if ok:
        for parts, data in results:
            print(f"saved: {write(out, parts, data, a.force)}")
    elif results:
        print(f"not saved, the script failed: {len(results)} file(s)")
    if pictures:
        folder = previews()
        for parts, data in pictures:
            print(f"preview: {write(folder, parts, data, False)}")
    for name in refused:
        print(f"refused: {name!r} (hidden, a link, or a name agents' settings use)")
    if ok and not results:
        print("nothing in out/: the script must write its files there")
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
