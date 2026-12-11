# dotfiles

macOS terminal setup: zsh + [zsh-autocomplete](https://github.com/marlonrichert/zsh-autocomplete) +
[starship](https://starship.rs) + [fzf](https://github.com/junegunn/fzf) (Ctrl-R only) +
zsh-syntax-highlighting, plus two iTerm2 key mappings.

## Install on a new Mac

Prereqs: [Homebrew](https://brew.sh) and git (`xcode-select --install`).

```sh
git clone https://github.com/sublimeye/dotfiles.git ~/dotfiles && ~/dotfiles/install.sh
```

Run it from **Terminal.app** with iTerm2 quit, so the iTerm key mappings stick. If you run it inside iTerm2,
everything else is applied and the script tells you to re-run for the iTerm part (`./install.sh --no-brew`).

Options: `--dry-run`, `--copy` (copy instead of symlink), `--no-brew`, `--no-zed`, `--no-iterm`.

The script is safe to re-run. Any file it replaces is moved to `~/.terminal-setup-backup-<timestamp>/`.
Machine-specific settings go in `~/.zshrc.local`, which isn't in the repo.

## What it does

| Step | Result |
|---|---|
| `Brewfile` | `starship`, `fzf`, `zsh-syntax-highlighting`; Zed via cask (the `$EDITOR`) |
| zsh-autocomplete | cloned to `~/Repos/marlonrichert/zsh-autocomplete`, pinned to `c7b6550` (Dec 2023) |
| `zsh/` | symlinks `~/.zshrc`, `~/.zprofile`, `~/.zshenv` |
| `starship/starship.toml` | → `~/.config/starship.toml` |
| `git/ignore` | → `~/.config/git/ignore` (global gitignore), plus `push.autoSetupRemote` and `git uncommit` |
| completions | caches `_deno`, `_kubectl`, `_rustup` in `~/.zsh/completions` for the tools that are installed |
| iTerm2 | Cmd+Backspace → `^U` (kill line); Option+Fwd-Delete → `Esc d` (kill word) |

## Behaviour

- **History:** 100k entries, shared live across tabs, with timestamps. Duplicates are dropped, and a command
  starting with a space is never saved.
- **Completion:** zsh-autocomplete's as-you-type menu. If a command's completer finds nothing, it falls back
  to file names.
- **Keys:** Ctrl-R opens fzf history search. Ctrl-T (transpose) and Alt-C (capitalize) keep their stock zsh
  behaviour.
- **Prompt:** starship with battery and gcloud off. Command time shows only for commands of 2s or more.
- **Toolchains:** nvm/pyenv/opam load lazily, on first use. Node comes from nvm's default alias without
  sourcing `nvm.sh`. Anything not installed is skipped.

Toolchains themselves (nvm, pyenv, deno/dvm, rustup, go, opam, kubectl) are not installed by this repo.
Install whichever you need, then run `refresh-completions`.
