#!/usr/bin/env bash
# Replicates the zsh + starship + fzf + iTerm2 terminal setup on this machine.
# Safe to re-run. Any file it replaces is moved to ~/.terminal-setup-backup-<timestamp>/.
#
#   ./install.sh               symlink config into $HOME, install deps, iTerm keys
#   ./install.sh --copy        copy files instead of symlinking (no repo needed afterwards)
#   ./install.sh --no-brew     skip Homebrew packages
#   ./install.sh --no-zed      don't install Zed (EDITOR stays unset if zed is missing)
#   ./install.sh --no-iterm    skip the two iTerm2 key mappings
#   ./install.sh --dry-run     print what would happen, change nothing
set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AUTOCOMPLETE_REPO="https://github.com/marlonrichert/zsh-autocomplete.git"
AUTOCOMPLETE_REV="c7b65508fd3a016dc9cdb410af9ee7806b3f9be1"   # same commit as the source machine
AUTOCOMPLETE_DIR="$HOME/Repos/marlonrichert/zsh-autocomplete"
BACKUP="$HOME/.terminal-setup-backup-$(date +%Y%m%d-%H%M%S)"

MODE=link BREW=1 ZED=1 ITERM=1 DRY=0
for a in "$@"; do
  case "$a" in
    --copy) MODE=copy ;; --no-brew) BREW=0 ;; --no-zed) ZED=0 ;;
    --no-iterm) ITERM=0 ;; --dry-run|-n) DRY=1 ;;
    -h|--help) sed -n '2,11p' "$0"; exit 0 ;;
    *) echo "unknown option: $a" >&2; exit 1 ;;
  esac
done

say() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
run() { if (( DRY )); then echo "   [dry-run] $*"; else "$@"; fi; }

place() {  # place <repo file> <target in $HOME>
  local src="$HERE/$1" dst="$2"
  if [[ -L $dst && "$(readlink "$dst")" == "$src" ]]; then echo "   ok      $dst"; return; fi
  if [[ -e $dst || -L $dst ]]; then
    run mkdir -p "$BACKUP/$(dirname "${dst#$HOME/}")"
    run mv "$dst" "$BACKUP/${dst#$HOME/}"
    echo "   backup  $dst -> $BACKUP/"
  fi
  run mkdir -p "$(dirname "$dst")"
  if [[ $MODE == copy ]]; then run cp "$src" "$dst"; else run ln -s "$src" "$dst"; fi
  echo "   $MODE    $dst"
}

# ── 1. Homebrew packages ────────────────────────────────────────────────────
if (( BREW )); then
  if ! command -v brew >/dev/null; then
    for b in /opt/homebrew/bin/brew /usr/local/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
      [[ -x $b ]] && eval "$($b shellenv)" && break
    done
  fi
  if ! command -v brew >/dev/null; then
    echo "Homebrew not found. Install it first (https://brew.sh), or re-run with --no-brew." >&2
    exit 1
  fi
  say "Homebrew packages (Brewfile)"
  run brew bundle --file="$HERE/Brewfile"
  if (( ZED )) && [[ $(uname) == Darwin ]] && ! command -v zed >/dev/null; then
    say "Zed (editor)"
    run brew install --cask zed
  fi
fi

# ── 2. zsh-autocomplete, pinned ─────────────────────────────────────────────
say "zsh-autocomplete @ ${AUTOCOMPLETE_REV:0:7}"
if [[ ! -d $AUTOCOMPLETE_DIR/.git ]]; then
  run mkdir -p "$(dirname "$AUTOCOMPLETE_DIR")"
  run git clone --quiet "$AUTOCOMPLETE_REPO" "$AUTOCOMPLETE_DIR"
fi
if (( ! DRY )); then
  git -C "$AUTOCOMPLETE_DIR" fetch --quiet origin
  git -C "$AUTOCOMPLETE_DIR" -c advice.detachedHead=false checkout --quiet "$AUTOCOMPLETE_REV"
fi

# ── 3. Config files ─────────────────────────────────────────────────────────
say "Config files ($MODE)"
place zsh/.zshrc              "$HOME/.zshrc"
place zsh/.zprofile           "$HOME/.zprofile"
place zsh/.zshenv             "$HOME/.zshenv"
place starship/starship.toml  "$HOME/.config/starship.toml"
place git/ignore              "$HOME/.config/git/ignore"

# ── 4. git settings (merged into ~/.gitconfig, nothing else touched) ────────
say "git settings"
run git config --global push.autoSetupRemote true
run git config --global alias.uncommit 'reset --soft HEAD~1'

# ── 5. Cached completions for tools that are installed ──────────────────────
say "Completion cache (~/.zsh/completions)"
C="$HOME/.zsh/completions"
run mkdir -p "$C"
gen() {  # gen <tool> <outfile> <args...>
  command -v "$1" >/dev/null || return 0
  if (( DRY )); then echo "   [dry-run] $* > $C/$2"; else "$1" "${@:3}" > "$C/$2" && echo "   $C/$2"; fi
}
gen deno    _deno    completions zsh
gen kubectl _kubectl completion zsh
gen rustup  _rustup  completions zsh

# ── 6. iTerm2 key mappings ──────────────────────────────────────────────────
#   Cmd+Backspace        -> send hex 0x15 (^U, kill the whole line)
#   Option+Fwd-Delete    -> send Esc d   (kill next word)
if (( ITERM )) && [[ $(uname) == Darwin ]]; then
  say "iTerm2 key mappings"
  if [[ ${TERM_PROGRAM:-} == iTerm.app ]]; then
    echo "   skipped: iTerm2 is running this script and would overwrite the change on quit."
    echo "   Quit iTerm2, then run from Terminal.app:  $HERE/install.sh --no-brew"
  elif pgrep -xq iTerm2; then
    echo "   skipped: quit iTerm2 first, then re-run (it overwrites prefs on quit)."
  else
    tmp="$(mktemp -t iterm).plist"
    defaults export com.googlecode.iterm2 "$tmp" 2>/dev/null || /usr/bin/plutil -create xml1 "$tmp"
    PB=/usr/libexec/PlistBuddy
    $PB -c 'Print :GlobalKeyMap' "$tmp" >/dev/null 2>&1 || $PB -c 'Add :GlobalKeyMap dict' "$tmp"
    addkey() {  # addkey <key> <action> <text>
      $PB -c "Delete ':GlobalKeyMap:${1}'" "$tmp" 2>/dev/null || true
      $PB -c "Add ':GlobalKeyMap:${1}' dict" \
          -c "Add ':GlobalKeyMap:${1}:Action' integer $2" \
          -c "Add ':GlobalKeyMap:${1}:Text' string $3" \
          -c "Add ':GlobalKeyMap:${1}:Version' integer 2" \
          -c "Add ':GlobalKeyMap:${1}:Apply Mode' integer 0" \
          -c "Add ':GlobalKeyMap:${1}:Escaping' integer 2" "$tmp"
    }
    if (( DRY )); then
      echo "   [dry-run] would add Cmd+Backspace -> ^U and Option+FwdDelete -> Esc d"
    else
      addkey 0x7f-0x100000-0x33-0x1  11 0x15   # Send Hex Code
      addkey 0xf728-0x80000-0x75-0x1 10 d      # Send Escape Sequence
      defaults import com.googlecode.iterm2 "$tmp"
      echo "   added Cmd+Backspace -> ^U, Option+FwdDelete -> Esc d"
    fi
    rm -f "$tmp"
  fi
fi

# ── 7. Default shell ────────────────────────────────────────────────────────
if [[ ${SHELL##*/} != zsh ]]; then
  echo
  echo "Your login shell is $SHELL. Switch with:  chsh -s $(command -v zsh)"
fi

echo
(( DRY )) && echo "Dry run: nothing changed." || {
  echo "Done. Open a new terminal tab."
  [[ -d $BACKUP ]] && echo "Replaced files are in $BACKUP"
}
echo "Machine-specific bits go in ~/.zshrc.local (sourced near the end of .zshrc)."
