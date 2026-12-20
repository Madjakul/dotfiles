# ~/.config/zsh/homelab.zsh: `hl`, one command to look at both homelab servers.
# Loaded by ~/.zshrc. Uses the SSH hosts `pi` and `tiny` that
# scripts/setup-homelab.sh writes to ~/.ssh/config.d/homelab. Read-only except
# `hl bundle` and `hl values HOST`, which copy to a server's home directory.
#
#   hl ps                     every container on both machines, with its state
#   hl logs tiny forgejo      one container's log, followed live (Ctrl-C stops watching)
#   hl timers pi              scheduled jobs on that machine and when each runs next
#   hl failed                 systemd units in a failed state, on both machines
#   hl disk                   free space on both machines
#   hl kuma                   tunnel to the Tiny's Uptime Kuma at http://localhost:3002
#   hl bundle pi homelab-v4   copy that folder to the machine's home folder
#   hl ssh tiny               plain ssh (same as `ssh tiny`)
#   hl values [pi]            load ~/.config/homelab/env in this shell, or copy it to a server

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

# Set the env file's values in this shell, so the guide's blocks can say $PI_HOST or
# $HOMELAB_DOMAIN. Read as text, never sourced; not exported, so the programs you start
# (agents included) do not inherit them.
_hl_values() {
  emulate -L zsh; setopt extendedglob
  local f=~/.config/homelab/env key val; local -a names
  [[ -r $f ]] || { print -u2 -- "hl values: no $f (run scripts/setup-homelab.sh)"; return 1; }
  while IFS='=' read -r key val || [[ -n $key ]]; do
    key=${key//[[:space:]]/}
    [[ $key == [A-Z][A-Z0-9_]# ]] || continue
    val=${val%%\#*}; val=${val##[[:space:]]#}; val=${val%%[[:space:]]#}
    val=${val#[\"\']}; val=${val%[\"\']}
    [[ -n $val ]] || continue
    typeset -g +x "$key=$val"; names+=($key)
  done < $f
  print -- "set in this shell: $names"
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
    values)
      [[ -n $1 ]] || { _hl_values; return; }
      [[ -r ~/.config/homelab/env ]] || { print -u2 -- "hl values: no ~/.config/homelab/env"; return 1; }
      ssh $1 'umask 077; mkdir -p ~/.config/homelab && cat > ~/.config/homelab/env' < ~/.config/homelab/env \
        && print -- "copied to $1:~/.config/homelab/env" ;;
    ssh)
      _hl_need_host "$1" ssh || return
      ssh "$@" ;;
    help|-h|--help|*)
      sed -n '6,14p' $_HL_FILE 2>/dev/null || print -- "hl ps|logs|timers|failed|disk|kuma|bundle|ssh|values"
      [[ $cmd == (help|-h|--help) ]] || return 2 ;;
  esac
}

# Tab completion: subcommands, then hosts
_hl() {
  if (( CURRENT == 2 )); then
    compadd ps logs timers failed disk kuma bundle ssh values help
  elif (( CURRENT == 3 )) && [[ ${words[2]} == (logs|timers|bundle|ssh|values) ]]; then
    compadd $HL_HOSTS
  elif (( CURRENT == 4 )) && [[ ${words[2]} == bundle ]]; then
    _files -/
  fi
}
(( $+functions[compdef] )) && compdef _hl hl
