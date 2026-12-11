# ─────────────────────────────────────────────────────────────────────────────
#  PATH  —  typeset -U keeps it de-duplicated automatically
# ─────────────────────────────────────────────────────────────────────────────
typeset -U path PATH fpath FPATH

# node: take nvm's *default* alias without paying the 600ms to source nvm.sh
if [[ -r $HOME/.nvm/alias/default ]]; then
  _nvm_v=$(<$HOME/.nvm/alias/default)
  _nvm_dir=( $HOME/.nvm/versions/node/v${_nvm_v}*(N/on) )
  (( $#_nvm_dir )) && path=( $_nvm_dir[1]/bin $path )
  unset _nvm_v _nvm_dir
fi

# Missing dirs are harmless; typeset -U drops duplicates.
path=(
  $HOME/.local/bin
  $HOME/.pyenv/shims            # what `pyenv init --path` does, minus a bash fork
  $HOME/.dvm/bin                # deno
  $HOME/.opam/default/bin       # ocaml
  $HOME/go/bin
  $HOME/.cargo/bin
  $path
)

# ─────────────────────────────────────────────────────────────────────────────
#  Lazy toolchain loaders — the heavy init only runs if you actually type these
#  (each is defined only if that toolchain is installed)
# ─────────────────────────────────────────────────────────────────────────────
if [[ -r $HOME/.nvm/nvm.sh ]]; then
  nvm() {                                 # was: 623ms every shell
    unfunction nvm node npm npx 2>/dev/null
    export NVM_DIR="$HOME/.nvm"
    source "$NVM_DIR/nvm.sh"
    nvm "$@"
  }
fi

if (( $+commands[pyenv] )); then
  pyenv() {                               # was: 127ms every shell
    unfunction pyenv
    eval "$(command pyenv init - zsh)"
    pyenv "$@"
  }
fi

if (( $+commands[opam] )); then
  opam() {                                # was: 88ms every shell
    unfunction opam
    eval "$(command opam env)"
    command opam "$@"
  }
fi

# ─────────────────────────────────────────────────────────────────────────────
#  History
# ─────────────────────────────────────────────────────────────────────────────
HISTFILE=$HOME/.zsh_history
HISTSIZE=100000            # entries kept in memory
SAVEHIST=100000            # entries written to disk

setopt EXTENDED_HISTORY      # record timestamp + duration per command
setopt INC_APPEND_HISTORY    # write as you go, not only on a clean exit
setopt SHARE_HISTORY         # new tabs see what other tabs just ran
setopt HIST_IGNORE_DUPS      # don't store a command identical to the one before
setopt HIST_IGNORE_SPACE     # leading space = keep this one out of history
setopt HIST_REDUCE_BLANKS    # tidy up whitespace before storing
setopt HIST_VERIFY           # history expansion expands, waits for Enter
setopt HIST_FCNTL_LOCK       # safer concurrent writes from many tabs

# ─────────────────────────────────────────────────────────────────────────────
#  Completions
# ─────────────────────────────────────────────────────────────────────────────
# Cached completion functions live here; compinit autoloads them on demand,
# so each one costs 0ms at startup. Regenerate with: refresh-completions
fpath=( $HOME/.zsh/completions $fpath )

refresh-completions() {
  local d=$HOME/.zsh/completions
  mkdir -p $d
  command -v deno    >/dev/null && deno completions zsh    > $d/_deno
  command -v kubectl >/dev/null && kubectl completion zsh  > $d/_kubectl
  command -v rustup  >/dev/null && rustup completions zsh  > $d/_rustup
  rm -f $d/*.zwc
  echo "refreshed: ${d}  (open a new shell to pick them up)"
}

# zsh-autocomplete runs its own compinit, so don't call compinit before it.
# Pinned by install.sh to the same commit as the source machine.
ZSH_AUTOCOMPLETE_DIR=${ZSH_AUTOCOMPLETE_DIR:-$HOME/Repos/marlonrichert/zsh-autocomplete}
if [[ -r $ZSH_AUTOCOMPLETE_DIR/zsh-autocomplete.plugin.zsh ]]; then
  source $ZSH_AUTOCOMPLETE_DIR/zsh-autocomplete.plugin.zsh
else
  print -u2 "zsh-autocomplete not found at $ZSH_AUTOCOMPLETE_DIR (run install.sh)"
  autoload -Uz compinit && compinit
fi

# If a command's own completer produces nothing, fall back to plain files
# rather than leaving you with an empty menu.
zstyle ':completion:*' completer _expand _complete _files

# ─────────────────────────────────────────────────────────────────────────────
#  Prompt
# ─────────────────────────────────────────────────────────────────────────────
(( $+commands[starship] )) && eval "$(starship init zsh)"

# ─────────────────────────────────────────────────────────────────────────────
#  fzf  —  Ctrl-R only.
#    `fzf --zsh` also grabs Ctrl-T and Alt-C; both are put back to their stock
#    zsh widgets below so ^R is the only key whose behaviour changes.
#    Must load after zsh-autocomplete so fzf's ^R binding is the one that wins.
# ─────────────────────────────────────────────────────────────────────────────
(( $+commands[fzf] )) && eval "$(fzf --zsh)"
bindkey '^T' transpose-chars
bindkey '^[c' capitalize-word
bindkey '^[[3;3~' kill-word        # Option+Fwd-Delete -> delete next word

# ─────────────────────────────────────────────────────────────────────────────
#  Editor (Claude Code Ctrl+G, git commit, etc.)
# ─────────────────────────────────────────────────────────────────────────────
if (( $+commands[zed] )); then
  export VISUAL="zed --wait"
  export EDITOR="zed --wait"
fi

# ─────────────────────────────────────────────────────────────────────────────
#  Machine-local overrides (not in the repo)
# ─────────────────────────────────────────────────────────────────────────────
[[ -r $HOME/.zshrc.local ]] && source $HOME/.zshrc.local

# ─────────────────────────────────────────────────────────────────────────────
#  Syntax highlighting  —  MUST stay last: it wraps every ZLE widget that
#  exists at the time it loads, so anything that defines widgets (i.e.
#  zsh-autocomplete, above) has to be sourced before it.
# ─────────────────────────────────────────────────────────────────────────────
ZSH_HIGHLIGHT_HIGHLIGHTERS=( main brackets )
_zsh_hl=${HOMEBREW_PREFIX:-/opt/homebrew}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
[[ -r $_zsh_hl ]] && source $_zsh_hl
unset _zsh_hl
