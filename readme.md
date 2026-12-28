# dotfiles

zsh, kitty, helix, tmux, mux, termux and emrix setup.

## On a new machine

```sh
curl -fsSL https://raw.githubusercontent.com/yemrearslan/.dotfiles/master/install | sh
```

It clones this repo to `~/.dotfiles` and links everything into place (`settle`; safe to run again).
What was there before is kept as `<name>.bak`.

## Keeping it in sync

`up` updates the packages of the system and, before that, pulls this repo.
Changes made on a machine are not pushed by themselves:

```sh
dots            # what is waiting
dots diff
dots push "what changed"
```

Machine-only settings go to `~/.shell.zsh`, which is not part of any repo.

Public repo: nothing secret belongs here.
