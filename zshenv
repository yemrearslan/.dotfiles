#!/bin/zsh
# zsh reads its own files from ~/.config/zsh (linked to ~/.dotfiles/zsh)
export ZDOTDIR=$HOME/.config/zsh

# rust: cargo on the PATH for non-interactive shells too (ssh host cargo ...)
[ -f "$HOME/.cargo/env" ] && . "$HOME/.cargo/env"
