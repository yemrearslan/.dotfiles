# kitty tab titles: the device's name while idle at home, the directory elsewhere, the command while it runs.
# Only a shell kitty itself started has KITTY_SHELL_INTEGRATION here (not one in mux, tmux or over ssh);
# no-title turns off kitty's own titles, which would overwrite these.
if [[ -n "$KITTY_SHELL_INTEGRATION" ]]; then
    KITTY_SHELL_INTEGRATION+=" no-title"
    _title_precmd() {
        local t='%(4~|…/%3~|%~)'
        [[ $PWD == $HOME ]] && t='%m'
        print -rn -- $'\e]2;'"${(%)t}"$'\a'
    }
    _title_preexec() { print -rn -- $'\e]2;'"${(V)1}"$'\a' }
    autoload -Uz add-zsh-hook && add-zsh-hook precmd _title_precmd && add-zsh-hook preexec _title_preexec
fi
