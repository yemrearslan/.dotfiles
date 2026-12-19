# The prompt, two lines:
#   ╭─ user at host in dir on branch <state>  date - time
#   ╰─(venv) <char>
# The git part costs one `git status` per prompt, and nothing at all outside a repository.

bindkey "^[[3~" delete-char         # delete key deletes (instead of typing ~)
bindkey "^[[H"  beginning-of-line   # home
bindkey "^[[F"  end-of-line         # end

setopt prompt_subst

_c(){ print -rn -- "%F{$1}$2%f" }   # _c <color> <text>
local green=040 blue=033 dim=239 yellow=226 git_red=202 orange=130 pink=140 red=124 branch=147

typeset -g _prompt_dirty="$(_c $git_red "    ")"
typeset -g _prompt_clean="$(_c $green " 󰕥 ")"
typeset -g _prompt_char_git="$(_c $yellow )"
typeset -g _prompt_char_plain="$(_c $yellow 󰁔)"
typeset -g _prompt_git _prompt_char

# sets $_prompt_git ("on branch <state>") and $_prompt_char before each prompt
_prompt_precmd() {
    _prompt_git="" _prompt_char=$_prompt_char_plain
    local dir=$PWD
    while [[ ! -e $dir/.git ]]; do      # no .git up to the root: not a repository, no git call
        [[ $dir == / || -z $dir ]] && return
        dir=${dir:h}
    done
    local -a lines
    lines=("${(@f)$(GIT_OPTIONAL_LOCKS=0 command git status --porcelain -b --ignore-submodules=dirty 2>/dev/null)}")
    [[ $lines[1] == '## '* ]] || return
    local ref=${${lines[1]#\#\# }%%...*}
    ref=${ref#No commits yet on }
    ref=${ref%% \[*}
    if [[ $ref == 'HEAD (no branch)' ]]; then
        ref=$(command git describe --tags --exact-match HEAD 2>/dev/null || command git rev-parse --short HEAD 2>/dev/null)
    fi
    local state=$_prompt_clean
    (( $#lines > 1 )) && state=$_prompt_dirty
    _prompt_git="%F{239}on %F{147}${ref//\%/%%}${state}"
    _prompt_char=$_prompt_char_git
}
autoload -Uz add-zsh-hook && add-zsh-hook precmd _prompt_precmd

local user="$(_c $green %n)" host
case $HOST in
    macbook) host="$(_c $blue $HOST)" ;;
    machine) host="$(_c $red $HOST)" ;;
    Makina)  host="$(_c $orange $HOST)" ;;
    *)       host="$(_c $yellow $HOST)" ;;
esac
if [[ "$distro" == "termux" ]]; then    # Android has no hostname worth showing: name the device by its model
    user="$(_c $green emre)"
    case "$(/system/bin/getprop ro.product.model)" in
        SM-X710)  host="$(_c $red tabs9)" ;;
        SM-S928B) host="$(_c $pink s24ultra)" ;;
        SM-S908B) host="$(_c $yellow s10plus)" ;;
        *)        host="$(_c $blue galaxy)" ;;
    esac
fi

PROMPT="$(_c $yellow ╭─) $user $(_c $dim at) $host $(_c $dim in) $(_c $yellow '%~') \${_prompt_git} %D{%d.%m.%Y} - $(_c $pink '%*')
$(_c $yellow ╰─)\${VIRTUAL_ENV:+(\${VIRTUAL_ENV:t}) }\${_prompt_char} "
