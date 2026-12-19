# Birden fazla Claude Code hesabı (personal / work)
#   personal -> ~/.claude        (varsayılan config dizini)
#   work     -> ~/.claude-work   (CLAUDE_CONFIG_DIR ile)
#
# `claude` her çalıştırıldığında hangi hesabın kullanılacağını sorar (↑/↓ veya j/k, Enter).
# Sormadan çalıştırmak için:
#   claude-personal ...   /  claude-work ...
#   CLAUDE_ACCOUNT=work claude ...
# CLAUDE_CONFIG_DIR zaten ayarlıysa ya da terminal etkileşimli değilse sormaz.

typeset -gA CLAUDE_ACCOUNT_DIRS=(
  personal "$HOME/.claude"
  work     "$HOME/.claude-work"
)
typeset -ga CLAUDE_ACCOUNT_ORDER=(personal work)

# Hesaba göre terminal arka planı (boş = terminalin kendi rengi).
# Claude çalıştığı sürece uygulanır, çıkınca eski haline döner.
# tmux içinde pane stili, dışında OSC 11 (kitty vb.) kullanılır.
typeset -gA CLAUDE_ACCOUNT_BG=(
  personal ""
  work     "#0f1b33"   # koyu lacivert
)

_claude_bg_set() {
  local bg=$1
  [[ -z $bg ]] && return
  if [[ -n $TMUX && -n $TMUX_PANE ]]; then
    tmux select-pane -t "$TMUX_PANE" -P "bg=$bg" 2>/dev/null
  else
    print -n -- $'\e]11;'"$bg"$'\a' >/dev/tty
  fi
}

_claude_bg_reset() {
  local bg=$1
  [[ -z $bg ]] && return
  if [[ -n $TMUX && -n $TMUX_PANE ]]; then
    tmux set -p -t "$TMUX_PANE" -u window-style \; set -p -t "$TMUX_PANE" -u window-active-style 2>/dev/null
  else
    print -n -- $'\e]111\a' >/dev/tty
  fi
}

_claude_run_account() {
  local account=$1; shift
  local bg=${CLAUDE_ACCOUNT_BG[$account]}
  [[ -t 1 ]] || bg=""
  _claude_bg_set "$bg"
  {
    if [[ $account == personal ]]; then
      command claude "$@"
    else
      CLAUDE_CONFIG_DIR="${CLAUDE_ACCOUNT_DIRS[$account]}" command claude "$@"
    fi
  } always {
    _claude_bg_reset "$bg"
  }
}

_claude_pick_account() {
  # Seçimi $REPLY'a yazar; iptalde 1 döner.
  local -a opts=($CLAUDE_ACCOUNT_ORDER)
  local n=${#opts} sel=1 key rest i
  local hide=$'\e[?25l' show=$'\e[?25h'
  setopt localoptions localtraps

  typeset -g _claude_stty_saved=$(stty -g </dev/tty)
  stty -echo </dev/tty
  print -n -- "$hide" >/dev/tty
  trap 'stty "$_claude_stty_saved" </dev/tty; print -n -- "\e[?25h" >/dev/tty' EXIT INT

  print -- "Hangi Claude hesabı? (↑/↓, Enter · q iptal)" >/dev/tty
  while true; do
    for (( i = 1; i <= n; i++ )); do
      if (( i == sel )); then
        print -- $'\e[2K  \e[1;36m❯ '"${opts[i]}"$'\e[0m' >/dev/tty
      else
        print -- $'\e[2K    '"${opts[i]}" >/dev/tty
      fi
    done

    read -rsk1 key </dev/tty || return 1
    case $key in
      $'\e')
        read -rsk2 -t 0.05 rest </dev/tty
        case $rest in
          '[A'|'OA') (( sel = sel > 1 ? sel - 1 : n )) ;;
          '[B'|'OB') (( sel = sel < n ? sel + 1 : 1 )) ;;
          '') return 1 ;;   # tek başına Esc
        esac ;;
      k) (( sel = sel > 1 ? sel - 1 : n )) ;;
      j) (( sel = sel < n ? sel + 1 : 1 )) ;;
      [1-9]) (( key <= n )) && sel=$key ;;
      $'\n'|$'\r') break ;;
      q) return 1 ;;
    esac
    print -n -- $'\e['"${n}A" >/dev/tty   # menüyü yeniden çizmek için yukarı çık
  done

  REPLY=${opts[sel]}
}

claude() {
  if [[ -n $CLAUDE_ACCOUNT ]]; then
    if [[ -z ${CLAUDE_ACCOUNT_DIRS[$CLAUDE_ACCOUNT]} ]]; then
      print -u2 "Bilinmeyen hesap: $CLAUDE_ACCOUNT (${(j:, :)CLAUDE_ACCOUNT_ORDER})"; return 1
    fi
    _claude_run_account "$CLAUDE_ACCOUNT" "$@"; return
  fi
  # Zaten bir hesap seçilmiş / etkileşimsiz kullanım -> doğrudan çalıştır
  if [[ -n $CLAUDE_CONFIG_DIR || ! -t 0 || ! -t 1 ]]; then
    command claude "$@"; return
  fi

  local REPLY
  _claude_pick_account || { print -u2 "İptal edildi."; return 130; }
  _claude_run_account "$REPLY" "$@"
}

claude-personal() { _claude_run_account personal "$@"; }
claude-work()     { _claude_run_account work "$@"; }
