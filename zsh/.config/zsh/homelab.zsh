# ~/.config/zsh/homelab.zsh: `hl`, one command to look at both homelab servers.
# Loaded by ~/.zshrc. Uses the SSH hosts `pi` and `tiny` that
# scripts/setup-homelab.sh writes to ~/.ssh/config.d/homelab. Read-only except
# `hl bundle`, which copies a folder to a server's home directory.
#
#   hl ps                     every container on both machines, with its state
#   hl logs tiny forgejo      one container's log, followed live (Ctrl-C stops watching)
#   hl timers pi              scheduled jobs on that machine and when each runs next
#   hl failed                 systemd units in a failed state, on both machines
#   hl disk                   free space on both machines
#   hl kuma                   tunnel to the Tiny's Uptime Kuma at http://localhost:3002
#   hl bundle pi homelab-v4   copy that folder to the machine's home folder
#   hl ssh tiny               plain ssh (same as `ssh tiny`)

typeset -g _HL_FILE=${${(%):-%x}:A}   # this file, for `hl help`
typeset -ga HL_HOSTS
(( ${#HL_HOSTS} )) || HL_HOSTS=(pi tiny)

_hl_title() { print -P "%F{blue}%B== $1%b%f"; }

# Run one command on every host; a host that does not answer is reported, not fatal.
_hl_each() {
  local h rc
  for h in $HL_HOSTS; do
    _hl_title $h
    ssh -o ConnectTimeout=5 -o BatchMode=yes $h "$1"; rc=$?
    (( rc == 255 )) && print -u2 -- "  $h unreachable (home Wi-Fi or Tailscale on? keys loaded: ssh-add -l)"
  done
}

_hl_need_host() {
  [[ -n $1 ]] && return 0
  print -u2 -- "usage: hl $2 ${HL_HOSTS[1]}|${HL_HOSTS[2]}${3:+ $3}"; return 2
}

hl() {
  local cmd=${1:-help}; (( $# )) && shift
  case $cmd in
    ps)
      _hl_each 'docker ps -a --format "table {{.Names}}\t{{.Status}}" | sed 1d | sort' ;;
    logs)
      _hl_need_host "$1" logs CONTAINER || return
      [[ -n $2 ]] || { print -u2 -- "usage: hl logs HOST CONTAINER"; return 2; }
      ssh -t $1 "docker logs -f --tail 200 ${(q)2}" ;;
    timers)
      _hl_need_host "$1" timers || return
      ssh $1 'systemctl list-timers --no-pager' ;;
    failed)
      _hl_each 'out=$(systemctl --failed --no-legend --no-pager); [ -n "$out" ] && echo "$out" || echo "  none"' ;;
    disk)
      _hl_each 'df -h -x tmpfs -x devtmpfs -x overlay -x squashfs -x efivarfs 2>/dev/null | awk "NR==1 || !seen[\$1]++"' ;;
    kuma)
      print -- "Uptime Kuma (the Tiny's) at http://localhost:3002 while this runs; Ctrl-C closes the tunnel."
      if [[ $OSTYPE == darwin* ]]; then (sleep 2; open http://localhost:3002) &!
      elif command -v xdg-open &>/dev/null; then (sleep 2; xdg-open http://localhost:3002 &>/dev/null) &!
      fi
      ssh -N -o ExitOnForwardFailure=yes -L 3002:127.0.0.1:3002 tiny ;;
    bundle)
      _hl_need_host "$1" bundle FOLDER || return
      [[ -d $2 ]] || { print -u2 -- "hl bundle: no folder '$2' here"; return 2; }
      scp -rq -- "$2" "$1:" && print -- "copied $2 to $1:~/${2:t}" ;;
    ssh)
      _hl_need_host "$1" ssh || return
      ssh "$@" ;;
    help|-h|--help|*)
      sed -n '6,13p' $_HL_FILE 2>/dev/null || print -- "hl ps|logs|timers|failed|disk|kuma|bundle|ssh"
      [[ $cmd == (help|-h|--help) ]] || return 2 ;;
  esac
}

# Tab completion: subcommands, then hosts
_hl() {
  if (( CURRENT == 2 )); then
    compadd ps logs timers failed disk kuma bundle ssh help
  elif (( CURRENT == 3 )) && [[ ${words[2]} == (logs|timers|bundle|ssh) ]]; then
    compadd $HL_HOSTS
  elif (( CURRENT == 4 )) && [[ ${words[2]} == bundle ]]; then
    _files -/
  fi
}
(( $+functions[compdef] )) && compdef _hl hl
