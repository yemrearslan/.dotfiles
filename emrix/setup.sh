#!/bin/bash
# Personal setup on top of emrix's Linux environment. `emrix linux install` (and
# `emrix linux dotfiles`) clones this repo to ~/.dotfiles and runs this as the user.
# Safe to run again: links only where nothing else is, packages with --needed.
# This repo is public: nothing secret here; the private keys repo is cloned only
# when an ssh key can reach it.
set -u
D="$HOME/.dotfiles"
step() { printf '\033[1m  -> %s\033[0m\n' "$*"; }

# ln -s, unless something that is not our link is already there
link() {
  local to="$1" at="$2"
  if [ -L "$at" ]; then
    [ "$(readlink "$at")" = "$to" ] || echo "     $at points elsewhere ($(readlink "$at")): left alone"
  elif [ -e "$at" ]; then
    echo "     $at exists: left alone"
  else
    ln -s "$to" "$at"
  fi
}

step "links into the dotfiles"
sh "$D/settle"

step "keys (private repo; needs an ssh key that can read it)"
if [ -d "$HOME/.keys/.git" ]; then
  echo "     ~/.keys is there"
elif GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=10" \
     git clone -q git@gitlab.com:yemrearslan/keys.git "$HOME/.keys" 2>/dev/null; then
  echo "     cloned to ~/.keys"
else
  echo "     skipped: no ssh key here can read it yet (run: sh ~/.dotfiles/settle keys)"
fi
[ -d "$HOME/.keys/ssh" ] && link .keys/ssh "$HOME/.ssh"

step "programs the zsh setup uses"
# aliases and functions in zsh/.zshrc and ~/.keys/preferences.zsh: ls/l/ll -> eza, top -> btop,
# speedtest -> speedtest-go, wake-windows -> wol; -bin packages: nothing to compile on the phone
want="eza btop bat jq wol"
aur="speedtest-go-bin"
sudo pacman -S --needed --noconfirm $want >/dev/null 2>&1 || echo "     some of: $want could not be installed"
if command -v paru >/dev/null; then
  paru -S --needed --noconfirm --skipreview $aur >/dev/null 2>&1 || echo "     AUR: $aur could not be installed"
else
  echo "     no paru yet (emrix linux aur): skipped $aur"
fi

step "zsh as the login shell"
if [ "$(getent passwd "$(id -u)" | cut -d: -f7)" != /usr/bin/zsh ]; then
  sudo usermod -s /usr/bin/zsh "$(id -un)" && echo "     new sessions start zsh"
fi
step "personal setup done"
