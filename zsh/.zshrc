# Public: nothing secret here. Secrets and private bits live in ~/.keys/preferences.zsh,
# machine-only bits in ~/.shell.zsh. Both are optional.

# ---------------------------------------------------------------- environment
DOTFILES=$HOME/.dotfiles
export PATH="$HOME/.cargo/bin:$PATH"
export PATH="$HOME/.local/bin:$PATH"
export PATH="$DOTFILES/bin:$PATH"
export EDITOR=hx
(( ! $+commands[hx] && $+commands[helix] )) && { export EDITOR=helix; alias hx=helix }    # Arch names it helix
export BROWSER="brave"
export COLORTERM=truecolor

# ---------------------------------------------------------------- history
HISTFILE=~/.cache/zshhistory
HISTSIZE=100000
SAVEHIST=100000
setopt extended_history     # when each command ran
setopt hist_ignore_dups     # not the same command twice in a row
setopt hist_ignore_space    # a command starting with a space is not saved (for the ones with a password in them)
setopt hist_reduce_blanks
setopt inc_append_history   # written as it runs, not when the terminal closes

# ---------------------------------------------------------------- shell
setopt autocd beep extendedglob multios
zstyle ':completion:*' matcher-list '' 'm:{a-zA-Z}={A-Za-z}' 'r:|=*' 'l:|=* r:|=*'

# colors: BSD ls, GNU ls / eza / completion lists, diff
autoload -U colors && colors
export LSCOLORS="Gxfxcxdxbxegedabagacad"
if [[ "$OSTYPE" != darwin* ]]; then
    [[ -z "$LS_COLORS" ]] && (( $+commands[dircolors] )) && eval "$(dircolors -b)"
    zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
fi
command diff --color /dev/null /dev/null &>/dev/null && alias diff='diff --color'

# completion: the full (slow) check once a day, the cached dump otherwise
[[ -d ~/.docker/completions ]] && fpath=(~/.docker/completions $fpath)
autoload -Uz compinit
if [[ -n $ZDOTDIR/.zcompdump(#qN.mh+24) || ! -e $ZDOTDIR/.zcompdump ]]; then compinit; else compinit -C; fi

# names that are functions below: an alias of the same name (an older shell, sourced again) would break the file
unalias bul ara al s up dots check-port kill-port burn clone restore cycle claude 2>/dev/null

function zsh_add_file() {       # zsh_add_file <file>: sourced if it is there
    [ -f "$1" ] && source "$1"
}
function zsh_add_plugin() {     # zsh_add_plugin <github user/repo>: cloned on first use, next to the zsh config
    local name=${1:t} dir=$ZDOTDIR/plugins/${1:t}
    if [ -d "$dir" ]; then
        zsh_add_file "$dir/$name.plugin.zsh" || zsh_add_file "$dir/$name.zsh"
    else
        git clone "https://github.com/$1.git" "$dir"
    fi
}

# ---------------------------------------------------------------- which system
# distro: macos | emrix | termux | arch | ubuntu | "not found"  (the prompt and ~/.keys read it)
if [[ "$OSTYPE" == darwin* ]]; then
    distro="macos"
elif [[ -x /usr/local/bin/emrix && -e /etc/arch-release ]]; then   # emrix (Android): Arch underneath
    distro="emrix"
elif [[ "$HOME" == *com.termux* ]]; then
    distro="termux"
else
    case "$(cat /etc/*elease 2>/dev/null)" in
        *Manjaro*|*EndeavourOS*|*Arch*) distro="arch" ;;
        *Ubuntu*|*Debian*)              distro="ubuntu" ;;   # apt systems
        *)                              distro="not found" ;;
    esac
fi

[[ "$distro" == "macos" ]] && eval "$(/opt/homebrew/bin/brew shellenv)"

# ---------------------------------------------------------------- finding things
# Ctrl-R   search the history            Ctrl-T   pick a file into the command line
# bul [x]  pick a file by name, open it  ara [x]  search inside files, open the hit at its line
# s        ssh, picks a host when none is given       al [x]  what was that alias again?
# cd x     also jumps to a directory visited before (zoxide); cdi picks from the list
# All of it is optional: without fzf / fd / rg / bat / zoxide the shell works as before.
_fd=${commands[fd]:-${commands[fdfind]:-}}        # Debian calls them fdfind and batcat
_bat=${commands[bat]:-${commands[batcat]:-}}
if (( $+commands[fzf] )); then
    source <(fzf --zsh 2>/dev/null)
    if (( ! $+widgets[fzf-history-widget] )); then      # fzf older than 0.48: the key bindings the package ships
        for _f in /usr/share/doc/fzf/examples/key-bindings.zsh /usr/share/fzf/key-bindings.zsh; do
            [[ -r $_f ]] && { source $_f; break }
        done
    fi
    export FZF_DEFAULT_OPTS="--height 60% --layout reverse --border rounded --info inline"
    if [[ -n $_fd ]]; then
        export FZF_DEFAULT_COMMAND="$_fd --type f --hidden --follow --exclude .git"
        export FZF_CTRL_T_COMMAND="$_fd --hidden --follow --exclude .git"
        export FZF_ALT_C_COMMAND="$_fd --type d --hidden --follow --exclude .git"
    fi
    [[ -n $_bat ]] && export FZF_CTRL_T_OPTS="--preview '$_bat --color=always --style=numbers --line-range=:200 {} 2>/dev/null'"

    bul() {
        local f
        f=$(fzf --query "$*" --select-1 --exit-0 ${_bat:+--preview="$_bat --color=always --style=numbers --line-range=:200 {} 2>/dev/null"}) && $EDITOR "$f"
    }
    ara() {
        (( $+commands[rg] )) || { print "ara needs ripgrep (rg)"; return 1 }
        local rg="rg --line-number --no-heading --color=always --smart-case" hit
        hit=$(fzf --ansi --disabled --query "$*" --delimiter : --prompt 'in files > ' \
                  --bind "start:reload:test -n {q} && $rg -- {q} || true" \
                  --bind "change:reload:sleep 0.1; test -n {q} && $rg -- {q} || true" \
                  --preview-window 'right,55%,+{2}/2' \
                  ${_bat:+--preview="$_bat --color=always --style=numbers --highlight-line {2} {1} 2>/dev/null"}) || return
        $EDITOR "${${(s.:.)hit}[1]}:${${(s.:.)hit}[2]}"
    }
    al() {      # aliases and functions of these dotfiles; enter puts the name on the command line
        local pick f
        pick=$( { alias | sed $'s/=/\t/'
                  for f in ${(ok)functions}; do
                      [[ $f != _* && $functions_source[$f] == (*/.zshrc|*/.dotfiles/*|*/.keys/*|*/.shell.zsh) ]] && print -r -- "$f"$'\t'"(function)"
                  done } | fzf --query "$*" --tabstop 22 ) || return
        print -z -- "${pick%%$'\t'*} "
    }
else
    alias bul="find . -name"
    alias ara="grep -rn"
    al() { { alias; print -l -- ${(ok)functions:#_*} } | grep -i -- "${1:-.}" }      # without fzf: a plain list
fi

_dots_ssh_hosts() {
    cat ~/.ssh/config ~/.ssh/other/*.conf(N) 2>/dev/null \
        | awk 'tolower($1) == "host" { for (i = 2; i <= NF; i++) if ($i !~ /[*?]/) print $i }' | sort -u
}
s() {
    local -a cmd=(ssh); (( $+commands[kitty] )) && cmd=(kitty +kitten ssh)
    if (( $# == 0 && $+commands[fzf] )); then
        local h; h=$(_dots_ssh_hosts | fzf --prompt 'ssh > ') || return
        print -s -- "s $h"          # into the history, as if it was typed
        set -- $h
    fi
    $cmd "$@"
}
compdef s=ssh
# tab after ssh / scp / rsync / s offers the hosts of ~/.ssh/config and the files it includes
zstyle -e ':completion:*:(ssh|scp|sftp|rsync|s):*' hosts 'reply=($(_dots_ssh_hosts))'

(( $+commands[zoxide] )) && eval "$(zoxide init zsh --cmd cd)"

# ---------------------------------------------------------------- prompt and plugins
zsh_add_file "$DOTFILES/zsh/plugins/prompt.zsh"
zsh_add_file "$DOTFILES/zsh/plugins/title.zsh"
zsh_add_file "$DOTFILES/zsh/plugins/claude-accounts.zsh"
zsh_add_plugin "zsh-users/zsh-autosuggestions"
zsh_add_plugin "zsh-users/zsh-syntax-highlighting"
zsh_add_plugin "hlissner/zsh-autopair"

# ---------------------------------------------------------------- git
function git-lazy() {
    git add .
    git commit -a -m "$1"
    git push -u origin $(git rev-parse --abbrev-ref HEAD)
}
function git-fixssh() {
    eval $(ssh-agent -s)
    ssh-add $DEFAULT_SSH_KEY
}

# ---------------------------------------------------------------- everyday
alias vi="$EDITOR"
alias vim="$EDITOR"
alias sudo='sudo '
alias sshconfig="$EDITOR ~/.ssh/config"
alias zshrc="$EDITOR ~/.config/zsh/.zshrc"
alias sourcezsh="source ~/.config/zsh/.zshrc"
alias top="btop"
alias mv='mv -iv'
alias cp='cp -iv'
alias ln='ln -iv'

if (( ${+aliases[l]} )); then unalias l; fi
if (( ${+aliases[ls]} )); then unalias ls; fi
if (( ${+aliases[ll]} )); then unalias ll; fi
if (( $+commands[eza] )); then
    function l(){ eza --icons=auto "$@" }
    function ls(){ eza --icons=auto "$@" }
    function ll(){ eza -lahg --icons=auto "$@" }
else                            # a machine without eza still lists
    function l(){ command ls --color=auto "$@" }
    function ls(){ command ls --color=auto "$@" }
    function ll(){ command ls -lah --color=auto "$@" }
fi

alias md='mkdir -p'
alias rd='rm -r'
alias mkdir='mkdir -p'
alias grep="grep --color='auto'"
alias wget="wget --hsts-file ~/.config/wget/wget-hsts"
# kitten HEIC/HEIF açamıyor: önce geçici JPEG'e çevrilir (Mac: sips, Linux: heif-convert)
unalias icat 2>/dev/null
function icat {
    local a tmp out n=0 ret=0
    local -a args cmd
    if (( $+commands[kitten] )); then
        cmd=(kitten icat)
    elif (( $+commands[kitty] )); then
        cmd=(kitty +kitten icat)
    else
        print -u2 "icat: kitten kurulu değil (tek dosya: github.com/kovidgoyal/kitty/releases)"
        return 127
    fi
    for a in "$@"; do
        if [[ "${a:l}" == *.(heic|heif) && -f "$a" ]]; then
            [[ -n "$tmp" ]] || tmp=$(mktemp -d) || return 1
            out="$tmp/$((++n)).jpg"
            if (( $+commands[sips] )); then
                sips -s format jpeg "${a:a}" --out "$out" &>/dev/null
            elif (( $+commands[heif-convert] )); then
                heif-convert "${a:a}" "$out" &>/dev/null
            else
                print -u2 "icat: $a için heif-convert gerekli (Debian/Ubuntu: libheif-examples, Arch: libheif)"
                ret=1
                continue
            fi
            [[ -s "$out" ]] && a="$out"
        fi
        args+=("$a")
    done
    # yalnızca çevrilemeyen HEIC verildiyse kitten'ı dosyasız çağırma
    if (( ! ret || $#args )); then
        "${cmd[@]}" "${args[@]}" || ret=$?
    fi
    [[ -n "$tmp" ]] && rm -rf -- "$tmp"
    return $ret
}
alias syze="du -hs *"
alias c="clear && l"
alias rsync="rsync -avAXESlHh --no-compress --info=progress2"
alias filetypes="for file in ./*(.); do file $file; done"

# docker / podman
alias dc="docker compose"
alias pc="podman compose"
alias de="docker exec -it"
alias pe="podman exec -it"
alias dcr="docker compose down && docker compose up -d --build && docker compose logs -f"   # rebuild and watch

# network
alias publicip="curlie ipinfo.io --pretty"
alias pi="curl -L https://ipgrab.io"
alias map="telnet mapscii.me"
alias weather="curl wttr.in/yenişehir+mersin"
alias serve="python3 -m http.server 9000"
check-port(){ss -plant | grep :$1}      # which pid uses that port
kill-port(){kill -9 $(lsof -t -i tcp:$1)}
tünelle(){ssh -L $1:127.0.0.1:$1 -N -f $2}   # tünelle <port> <host>

# media
alias mp3="yt-dlp -f bestaudio -x --audio-format mp3 "
alias matrix="neo-matrix"
function srt-offset(){
  mv $2 $2.bak
  ffmpeg -itsoffset $1 -i $2.bak -c copy $2
}

# disks
burn(){sudo dd if=$1 of=$2 oflag=direct status=progress}
clone(){sudo dd if=$1 status=progress | gzip -c > $2.img.gz}
restore(){sudo umount $2s1; gunzip -cd $1 | sudo dd of=$2 iflag=fullblock status=progress}

alias kitty-update="curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin"

# ---------------------------------------------------------------- per system
if [[ "$distro" == "macos" ]]; then
    export PAGER="moor"
    # packages: brew; on the Mac mini the homelab update follows (see ~/homelab/mac/update.sh)
    _up() {
      brew update && brew upgrade || return
      if [[ "$(scutil --get LocalHostName 2>/dev/null)" == macmini* && -x ~/homelab/mac/update.sh ]]; then
        ~/homelab/mac/update.sh "$@"
      fi
    }
    cycle(){system_profiler SPPowerDataType | grep -A3 -B7 "Condition" | grep "Cycle Count" | awk '{ sub(/^[ \t]+/, ""); print }'}
elif [[ "$distro" == "arch" ]]; then
    export PATH="/opt/cuda/bin:$PATH"
    _up(){ paru -Syu "$@" }
elif [[ "$distro" == "ubuntu" ]]; then
    _up(){ sudo apt update && sudo apt upgrade "$@" }
elif [[ "$distro" == "emrix" ]]; then
    # packages (Arch Linux ARM; sudo works with and without root)
    if (( $+commands[paru] )); then             # paru (emrix linux aur): the same commands, repos + AUR
      _up(){ paru -Syu "$@" }
      alias pacin="paru -S --needed"            # install (prefer -bin packages from the AUR: no compiling)
      alias pacrm="paru -Rns"                   # remove with unused dependencies
      alias pacs="paru -Ss"                     # search repos and AUR
      alias pacinfo="paru -Si"
      alias aurs="paru -Ss --aur"               # search the AUR only
    else
      _up(){ sudo pacman -Syu "$@" }
      alias pacin="sudo pacman -S --needed"     # install
      alias pacrm="sudo pacman -Rns"            # remove with unused dependencies
      alias pacs="pacman -Ss"                   # search
      alias pacinfo="pacman -Si"
    fi
    alias pacls="pacman -Qe"                    # what I installed
    alias pacown="pacman -Qo"                   # which package owns a file
    pacclean(){ sudo pacman -Sc --noconfirm; local o=($(pacman -Qdtq)); (( ${#o} )) && sudo pacman -Rns $o }
    # the device
    alias play="emrix play"
    alias ytd="emrix yt"
    alias o="emrix open"
    alias share="emrix share"
    alias clip="emrix clipboard set"
    alias paste="emrix clipboard get"
    alias wl="emrix wake-lock"
    alias wu="emrix wake-unlock"
    alias termux-wake-lock="emrix wake-lock"
    alias termux-wake-unlock="emrix wake-unlock"
    alias ash="emrix shell"                     # the device's own adb shell
    alias services="emrix service list"
    alias fastfetch="emrix fetch"
    alias speedtest="clear && speedtest-go"
    send-sms(){
      local number=$(emrix contacts | jq -r --arg n "$1" '.[] | select(.name == $n) | .number' | head -1)
      [[ -n "$number" ]] && emrix sms send -n "$number" "$2" || echo "no contact named $1"
    }
    emrix-backup(){ tar -C "$HOME" -zcf ~/storage/emrix-home-$(date +%F).tar.gz --exclude=.cache --exclude=storage . && ls -lh ~/storage/emrix-home-$(date +%F).tar.gz }
elif [[ "$distro" == "termux" ]]; then
    export TERM=xterm-256color
    export RISH_APPLICATION_ID="com.termux"
    _up(){ pkg upgrade "$@" }
    alias termux-backup="cd /data/data/com.termux/files && tar -zcvf /sdcard/termux-backup.tar.gz home usr"
    alias termux-restore="cd /data/data/com.termux/files && tar -zxf /sdcard/termux-backup.tar.gz --recursive-unlink --preserve-permissions"
    alias speedtest="clear && speedtest-go"
    alias fastfetch="fastfetch --logo-position top --logo android_small --logo-padding 1"
else
    echo "unknown distro"
fi

# ---------------------------------------------------------------- dotfiles and keys in sync
# dots            what is not pushed yet, in both repos
# dots sync       pull both; ~/.keys (private) is committed and pushed by itself,
#                 ~/.dotfiles (public) only says what is waiting
# dots diff       the waiting changes of ~/.dotfiles
# dots push [msg] commit and push ~/.dotfiles
# `up` runs `dots sync` first, so this happens without thinking about it.
zmodload zsh/datetime
dots() {
    local d=$HOME/.dotfiles k=$HOME/.keys
    local -x GIT_SSH_COMMAND="ssh -o BatchMode=yes -o ConnectTimeout=5"
    local -a g=(git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=8)
    case ${1:-status} in
    sync)
        _dots_pull $d dotfiles
        if [[ -d $k/.git ]]; then
            _dots_pull $k keys
            _dots_bookmarks
            _dots_bw
            if [[ -n "$($g -C $k status --porcelain)" ]]; then
                $g -C $k add -A && $g -C $k commit -q -m "backup: ${HOST%%.*} $(date +%F)" \
                    && $g -C $k push -q 2>/dev/null && print "keys: backed up" || print "keys: committed here, push failed"
            elif [[ -n "$($g -C $k log --oneline '@{u}..' 2>/dev/null)" ]]; then
                $g -C $k push -q 2>/dev/null && print "keys: pushed" || print "keys: push failed"
            fi
        fi
        dots status ;;
    status)
        local n=$($g -C $d status --porcelain | wc -l | tr -d ' ') a=$($g -C $d log --oneline '@{u}..' 2>/dev/null | wc -l | tr -d ' ')
        (( n + a )) && print "dotfiles: $n changed file(s), $a commit(s) not pushed  ->  dots diff, dots push"
        return 0 ;;
    diff) $g -C $d status --short && $g -C $d diff ;;
    test) sh $d/test ;;
    push)
        if [[ -z $DOTS_NOTEST && -f $d/test ]]; then
            sh $d/test || { print "dotfiles: the test failed, nothing pushed  (DOTS_NOTEST=1 dots push: without the test)"; return 1 }
        fi
        $g -C $d add -A
        [[ -z "$($g -C $d status --porcelain)" ]] || $g -C $d commit -q -m "${2:-update from ${HOST%%.*}}"
        $g -C $d push && print "dotfiles: pushed" ;;
    bw) _dots_bw now && dots sync ;;
    *) print "dots [sync|diff|test|push \"message\"|bw]" ;;
    esac
}
_dots_pull() {      # _dots_pull <repo> <name>: quiet when there is nothing new
    local before=$($g -C $1 rev-parse HEAD 2>/dev/null)
    if ! $g -C $1 fetch -q 2>/dev/null; then print "$2: offline, skipped"; return; fi
    if [[ -z "$($g -C $1 merge-base HEAD '@{u}' 2>/dev/null)" ]]; then
        # the history was started over upstream: take it, keep what was changed here
        $g -C $1 stash -q 2>/dev/null; $g -C $1 reset -q --hard '@{u}'; $g -C $1 stash pop -q 2>/dev/null
    else
        $g -C $1 pull -q --rebase --autostash 2>/dev/null || { $g -C $1 rebase --abort 2>/dev/null; print "$2: could not pull (see: git -C $1 status)"; return; }
    fi
    if [[ -n "$($g -C $1 diff --name-only --diff-filter=U 2>/dev/null)" ]]; then
        # what was changed here does not fit the new files: never leave conflict markers in files a shell reads
        $g -C $1 reset -q --hard; print "$2: the changes made here clash with the update; they are kept in: git -C $1 stash list"
    fi
    [[ $before == "$($g -C $1 rev-parse HEAD)" ]] || print "$2: updated (new terminals pick it up)"
}
_dots_bw() {        # a password-protected Bitwarden export into the private repo, once a week (dots bw: now)
    local bw=${(%):-%B%F{blue}Bitwarden%f%b}     # blue: this is not the sudo password
    local out=$k/backup/bitwarden.json skip=${XDG_CACHE_HOME:-$HOME/.cache}/dots-bw-skip
    [[ -d $k/backup && -z "$($g -C $k status --porcelain -- backup/bitwarden.json)" ]] || return 0
    local t=$($g -C $k log -1 --format=%ct -- backup/bitwarden.json 2>/dev/null)
    local days=$(( (EPOCHSECONDS - ${t:-0}) / 86400 ))
    if [[ -z $1 ]]; then
        (( days >= 7 )) || return 0
        if (( ! $+commands[bw] )) || [[ ! -t 0 ]]; then
            (( days > 21 )) && print "keys: the $bw export is $days days old (run 'up' on a machine that has bw)"
            return 0
        fi
        [[ "$(<$skip)" == "$(date +%F)" ]] 2>/dev/null && return 0
    fi
    (( $+commands[bw] )) || { print "keys: bw is not installed here"; return 1 }
    if [[ "$(bw status 2>/dev/null)" == *unauthenticated* ]]; then
        print "keys: no $bw export from here, bw is not logged in (bw login)"
        return 1
    fi
    local pw session
    read -rs "pw?$bw master password, for the weekly export (Enter: not today): "; print
    if [[ -z $pw ]]; then mkdir -p ${skip:h} && date +%F > $skip; return 1; fi
    session=$(BW_PW=$pw bw unlock --passwordenv BW_PW --raw 2>/dev/null)
    [[ -n $session ]] || { print "keys: wrong password or no connection, no export"; return 1 }
    BW_SESSION=$session bw sync >/dev/null 2>&1
    # the export is encrypted with the master password itself, so the file opens without the server
    BW_SESSION=$session bw export --format encrypted_json --password "$pw" --output $out.new >/dev/null 2>&1
    bw lock >/dev/null 2>&1
    if grep -q '"passwordProtected": *true' $out.new 2>/dev/null; then
        command mv -f $out.new $out && print "keys: new $bw export"
    else
        rm -f $out.new; print "keys: the $bw export failed, the old one is kept"; return 1
    fi
}
_dots_bookmarks() { # the Brave bookmarks of this Mac, into the private repo; asks once a month, Enter: yes
    local src="$HOME/Library/Application Support/BraveSoftware/Brave-Browser/Default/Bookmarks"
    [[ -f $src && -d $k/backup && -t 0 ]] || return 0
    local out=$k/backup/bookmarks-${HOST%%.*}.json asked=${XDG_CACHE_HOME:-$HOME/.cache}/dots-bookmarks-asked t a
    [[ -f $asked ]] && t=$(<$asked)
    (( EPOCHSECONDS - ${t:-0} >= 30 * 86400 )) || return 0
    # the mv/cp aliases have -i: "command" and -f, or they ask "overwrite?" with no as the default
    if (( $+commands[jq] )); then       # without the fields that change on every click
        jq 'del(.checksum) | walk(if type == "object" then del(.date_last_used) else . end)' "$src" > $out.new 2>/dev/null \
            || { rm -f $out.new; return 0 }
    else
        command cp -f "$src" $out.new
    fi
    mkdir -p ${asked:h} && print $EPOCHSECONDS > $asked
    if cmp -s $out.new $out; then rm -f $out.new; return 0; fi
    print -Pn "%F{208}back up the Brave bookmarks? [Y/n]%f "; read -r a
    if [[ $a == [nNhH]* ]]; then rm -f $out.new; else command mv -f $out.new $out && print "keys: Brave bookmarks backed up"; fi
}
up() { dots sync; (( $+functions[_up] )) && _up "$@" }

# ---------------------------------------------------------------- private and local
zsh_add_file "$HOME/.keys/preferences.zsh"
zsh_add_file "$HOME/.shell.zsh"

# on the phone (emrix) its own fetch, elsewhere fastfetch; not in a shell mux shares (it pushed the code off the screen)
if [ -n "$MUX_PAYLASIM" ]; then :; elif [ -d /system/bin ] && command -v emrix >/dev/null; then emrix fetch; elif (( $+commands[fastfetch] )); then fastfetch; fi
