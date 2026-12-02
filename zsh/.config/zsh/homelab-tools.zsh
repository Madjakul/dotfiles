# ~/.config/zsh/homelab-tools.zsh: toolbox shortcuts (from the homelab bundle, shared/toolbox/client).
# Loaded by ~/.zshrc. Needs two hosts in ~/.ssh/config.d/homelab, one per copy of the
# toolbox (same key for both); scripts/setup-homelab.sh writes them:
#   Host tools          the Pi's copy        (User tools, IdentityFile ~/.ssh/tools_ed25519)
#   Host tools-tiny     the Tiny's copy: faster for OCR and big photos
#
# Which copy runs your files: $TOOLS_HOST, default `tools` (the Pi).
#   toolson tiny   -> every command below uses the Tiny until you change it back
#   toolson pi     -> back to the Pi
# If the chosen copy is down, the command says so and suggests the other one.
#
#   scrub photo.jpg            -> photo-clean.jpg (metadata removed)
#   meta  letter.pdf           -> prints the metadata found
#   tint  photo.jpg [style]    -> photo-cyanotype.png (cyanotype|ecru|screentone|engraving)
#   shrink photo.jpg [px] [fmt]-> photo-small.jpeg (default 2048 px, jpeg)
#   ocr   scan.png [lang]      -> scan.txt (default fra+eng)

_tools_ext() { local e="${1##*.}"; print -r -- "${e:l}"; }
toolson() { case "$1" in tiny) export TOOLS_HOST=tools-tiny ;; pi) export TOOLS_HOST=tools ;;
            *) print -r -- "usage: toolson pi|tiny (now: ${TOOLS_HOST:-tools})"; return 2 ;; esac; }
# ssh to the chosen copy; exit code 255 means ssh itself failed (host down or unreachable).
# `command ssh` skips any shell function named ssh (kitten ssh, Ghostty's ssh
# integration): those run extra commands on the server, which the toolbox key's
# forced command refuses.
_tools() {
  local h=${TOOLS_HOST:-tools} rc other=tiny
  command ssh -o ConnectTimeout=5 "$h" "$@"; rc=$?
  if (( rc == 255 )); then
    [[ $h == tools-tiny ]] && other=pi
    print -u2 -- "toolbox on $h unreachable; try: toolson $other"
  fi
  return rc
}

scrub()  { local f; for f in "$@"; do
             _tools scrub "$(_tools_ext "$f")" < "$f" > "${f%.*}-clean.${f##*.}" \
               && print -r -- "$f -> ${f%.*}-clean.${f##*.}" || rm -f "${f%.*}-clean.${f##*.}"; done; }
meta()   { _tools inspect "$(_tools_ext "$1")" < "$1"; }
tint()   { local s="${2:-cyanotype}"; _tools tint "$s" < "$1" > "${1%.*}-$s.png" && print -r -- "${1%.*}-$s.png"; }
shrink() { local fmt="${3:-jpeg}"; _tools shrink --max "${2:-2048}" --format "$fmt" < "$1" > "${1%.*}-small.$fmt" \
             && print -r -- "${1%.*}-small.$fmt"; }
ocr()    { _tools ocr --lang "${2:-fra+eng}" < "$1" > "${1%.*}.txt" && print -r -- "${1%.*}.txt"; }
