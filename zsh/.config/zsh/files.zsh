# zsh/.config/zsh/files.zsh: name and find files by one rule (new-config.md, section 9).
#
#   files you keep   DATE_issuer_type_subject.ext    2026-12-03_edf_invoice_electricity.pdf
#   files you send   NAME_type_target_DATE.ext        surname-firstname_cv_2026-12.pdf
#
# Lowercase ASCII letters and digits; "-" joins the words of a field, "_" separates
# fields. DATE is YYYY-MM-DD, YYYY-MM or YYYY. The type comes from one list shared
# with the agents: agents/skills/file-naming/types.txt.
#
#   ff WORD...          files whose path contains every WORD; pick one, it opens (-l: list only)
#   fname FILE...       rename to the rule, asking each field (-s: a file you send)
#   namecheck [DIR]     names that break the rule (-r: also inside subfolders)
#   adminsync [-n]      copy ~/Documents/40-admin into the open Cryptomator vault (-n: preview)
#
# Private values belong in ~/.local/bin/private_aliases, never in this file:
#   export FNAME_SELF="surname-firstname"
#   export ADMIN_VAULT_DIR="/Volumes/Vault/40-admin"

: ${FILES_TYPES:=${DOTFILES:-$HOME/dotfiles}/agents/skills/file-naming/types.txt}

# Text -> a field of a file name: ASCII, lowercase, words joined by "-".
_files_slug() {
    python3 -I -c '
import re, sys, unicodedata
s = " ".join(sys.argv[1:])
for a, b in (("œ", "oe"), ("Œ", "oe"), ("æ", "ae"), ("Æ", "ae"), ("ß", "ss"),
             ("ø", "o"), ("Ø", "o"), ("ł", "l"), ("Ł", "l"), ("đ", "d"), ("Đ", "d")):
    s = s.replace(a, b)
s = re.sub(r"[\s_./\x27\u2019]+", "-", s)
s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
s = re.sub(r"[^a-z0-9-]", "", s)
print(re.sub(r"-+", "-", s).strip("-"))
' "$@"
}

_files_types() {
    [[ -r $FILES_TYPES ]] || return 1
    awk '!/^#/ && NF { print $1 }' "$FILES_TYPES"
}

_files_is_date() {
    [[ $1 =~ '^[0-9]{4}(-(0[1-9]|1[0-2])(-(0[1-9]|[12][0-9]|3[01]))?)?$' ]]
}

# A date already present in the old name, else the file's modification day.
_files_guess_date() {
    local name=${1:t} d
    if [[ $name =~ '(20[0-9]{2})[-_.]?(0[1-9]|1[0-2])[-_.]?(0[1-9]|[12][0-9]|3[01])' ]]; then
        d="${match[1]}-${match[2]}-${match[3]}"
    elif [[ $name =~ '(0[1-9]|[12][0-9]|3[01])[-_.](0[1-9]|1[0-2])[-_.](20[0-9]{2})' ]]; then
        d="${match[3]}-${match[2]}-${match[1]}"
    else
        zmodload -F zsh/stat b:zstat 2>/dev/null
        local -A st
        zstat -H st -F '%Y-%m-%d' -- "$1" 2>/dev/null && d=${st[mtime]}
    fi
    print -r -- $d
}

ff() {
    emulate -L zsh
    local list=0
    [[ $1 == -l ]] && { list=1; shift; }
    (( $# )) || { print -u2 "usage: ff [-l] WORD..."; return 2; }
    setopt extendedglob
    local -a candidates roots hits
    if (( ${#FF_ROOTS} )); then
        candidates=($FF_ROOTS)
    else
        candidates=($HOME/Documents $HOME/ai $HOME/Notes $HOME/Downloads)
    fi
    [[ -n $ADMIN_VAULT_DIR ]] && candidates+=(${ADMIN_VAULT_DIR:h})
    local r
    for r in $candidates; do [[ -d $r ]] && roots+=($r); done
    (( $#roots )) || { print -u2 "ff: none of the folders exists"; return 1; }
    if (( $+commands[fd] )); then
        hits=("${(@f)$(fd --type f . $roots 2>/dev/null)}")
    else
        hits=("${(@f)$(find $roots -type f ! -name '.*' 2>/dev/null)}")
    fi
    local w
    for w in "$@"; do
        hits=(${(M)hits:#(#i)*${(b)w}*})
    done
    (( $#hits )) || { print -u2 "ff: nothing matches $*"; return 1; }
    if (( list )) || [[ ! -t 1 ]] || (( ! $+commands[fzf] )); then
        print -rl -- $hits
        return 0
    fi
    local pick
    pick=$(print -rl -- $hits | fzf --select-1 --exit-0 --prompt="open> ") || return 1
    [[ -n $pick ]] || return 1
    if [[ $OSTYPE == darwin* ]]; then open -- "$pick"; else xdg-open "$pick" >/dev/null 2>&1 & fi
}

fname() {
    emulate -L zsh
    local send=0 yes=0
    while [[ $1 == -* ]]; do
        case $1 in
            -s) send=1 ;;
            -y) yes=1 ;;
            *) print -u2 "usage: fname [-s] [-y] FILE..."; return 2 ;;
        esac
        shift
    done
    (( $# )) || { print -u2 "usage: fname [-s] [-y] FILE..."; return 2; }
    local -a types
    types=(${(f)"$(_files_types)"})
    (( $#types )) || { print -u2 "fname: type list not found: $FILES_TYPES"; return 1; }

    local f date issuer kind subject target self ext new ans rc=0
    for f in "$@"; do
        [[ -f $f ]] || { print -u2 "fname: not a file: $f"; rc=1; continue; }
        print -r -- "── ${f:t}"
        ext=${${f:t:e}:l}
        date=$(_files_guess_date "$f")
        [[ $send == 1 ]] && date=$(date +%Y-%m-%d)
        read -r "ans?Date [$date]: " || return 1
        [[ -n $ans ]] && date=$ans
        _files_is_date "$date" || { print -u2 "  not YYYY-MM-DD, YYYY-MM or YYYY: $date"; rc=1; continue; }
        if (( send )); then
            self=${FNAME_SELF:-}
            if [[ -z $self ]]; then
                read -r "self?Your surname-firstname (set FNAME_SELF to skip this): " || return 1
            fi
            self=$(_files_slug "$self")
        else
            read -r "issuer?Issuer (who produced it): " || return 1
            issuer=$(_files_slug "$issuer")
            [[ -n $issuer ]] || { print -u2 "  an issuer is required"; rc=1; continue; }
        fi
        read -r "kind?Type (? lists them): " || return 1
        if [[ $kind == '?' ]]; then
            print -rC4 -- $types
            read -r "kind?Type: " || return 1
        fi
        kind=$(_files_slug "$kind")
        if (( ! ${types[(Ie)$kind]} )); then
            read -r "ans?  '$kind' is not in types.txt. Use it anyway? [y/N] " || return 1
            [[ $ans == [yY]* ]] || { rc=1; continue; }
        fi
        if (( send )); then
            read -r "target?Target, optional (who or what it is for): " || return 1
            target=$(_files_slug "$target")
            new="${self}_${kind}${target:+_$target}_${date}"
        else
            read -r "subject?Subject, optional (a few words): " || return 1
            subject=$(_files_slug "$subject")
            new="${date}_${issuer}_${kind}${subject:+_$subject}"
        fi
        new="${new}${ext:+.$ext}"
        if [[ ${f:t} == $new ]]; then
            print "  already named $new"
            continue
        fi
        if [[ -e ${f:h}/$new ]]; then
            print -u2 "  ${f:h}/$new already exists: nothing renamed"
            rc=1
            continue
        fi
        if (( ! yes )); then
            read -r "ans?  ${f:t} -> $new  Rename? [y/N] " || return 1
            [[ $ans == [yY]* ]] || continue
        fi
        mv -n -- "$f" "${f:h}/$new" && print "  renamed: $new"
    done
    return $rc
}

namecheck() {
    emulate -L zsh
    setopt extendedglob
    local recurse=0
    [[ $1 == -r ]] && { recurse=1; shift; }
    local dir=${1:-.}
    [[ -d $dir ]] || { print -u2 "namecheck: not a folder: $dir"; return 2; }
    local -a entries
    if (( recurse )); then
        entries=($dir/**/*(N))
    else
        entries=($dir/*(N))
    fi
    # Names that tools expect in capitals keep them.
    local -a usual=(AGENTS.md CLAUDE.md CLAUDE.local.md MEMORY.md SKILL.md Makefile Dockerfile)
    local e name bad=0
    local -a why
    for e in $entries; do
        name=${e:t}
        why=()
        if [[ $name != [a-z0-9._-]## ]] && (( ! ${usual[(Ie)$name]} )) && [[ $name != (README|LICENSE|CHANGELOG)* ]]; then
            why+=("characters: only a-z 0-9 . _ - allowed")
        fi
        [[ ${name:l} =~ '(^|[-_ ])(final|new|copy|copie|nouveau|definitif)([-_ .]|$)' || $name =~ '\([0-9]+\)' ]] \
            && why+=("word: use _v02 or _signed, not final, new, copy or (1)")
        [[ $name =~ '(^|[^0-9])(0[1-9]|[12][0-9]|3[01])[-_.](0[1-9]|1[0-2])[-_.](19|20)[0-9]{2}' ]] \
            && why+=("date: write it YYYY-MM-DD")
        [[ $name == CLAUDE(.local|).md && -e ${e:h}/AGENTS.md ]] \
            && why+=("agents: Claude Code ignores AGENTS.md beside a CLAUDE.md")
        if (( $#why )); then
            bad=1
            print -r -- "${e#./}"
            print -rl -- "    "${^why}
        fi
    done
    (( bad )) || print "namecheck: every name in $dir follows the rule"
    return $bad
}

adminsync() {
    emulate -L zsh
    local -a flags
    flags=(-rtv --exclude .DS_Store)
    [[ $1 == -n ]] && flags+=(-n)
    local src=$HOME/Documents/40-admin dst=${ADMIN_VAULT_DIR:-/Volumes/Vault/40-admin}
    [[ -d $src ]] || { print -u2 "adminsync: $src does not exist"; return 1; }
    [[ -d ${dst:h} ]] || { print -u2 "adminsync: the vault is not open (${dst:h} missing): unlock it in Cryptomator"; return 1; }
    [[ $1 == -n || -d $dst ]] || mkdir -p -- "$dst" || return 1
    rsync $flags "$src/" "$dst/" || return 1
    [[ $1 == -n ]] && print "\nPreview only: run adminsync to copy."
    print "Files deleted on the Mac stay in the vault: delete them there yourself."
}
