# Sourced from ~/.zshrc by setup.sh.
if [[ -x /opt/homebrew/bin/brew ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"
elif [[ -x /usr/local/bin/brew ]]; then
  eval "$(/usr/local/bin/brew shellenv)"
fi

autoload -Uz compinit && compinit

(( $+commands[nvim] )) && export EDITOR=nvim
(( $+commands[nvim] )) && alias vim=nvim
(( $+commands[eza] )) && alias ls='eza --group-directories-first'
(( $+commands[bat] )) && export BAT_THEME=ansi
(( $+commands[delta] )) && export GIT_PAGER=delta
(( $+commands[fzf] )) && source <(fzf --zsh)
# setup.sh sets DEV_SETUP_NO_PROMPT when you chose to keep your own prompt.
if (( $+commands[starship] )) && [[ -z $DEV_SETUP_NO_PROMPT ]]; then
  # Powerlevel10k would otherwise redraw its own prompt over this one.
  (( $+functions[powerlevel10k_plugin_unload] )) && powerlevel10k_plugin_unload
  eval "$(starship init zsh)"
fi

# r COMMAND: sync the current project, then run COMMAND in the same folder on the
# remote machine. The remote copy must have the same path under its home folder.
# The Mutagen session is named after the project folder, with "-" for any
# character other than a letter or digit. Quote shell syntax: r 'make && make test'
# Uses the SSH host "redhat"; set R_HOST to change it.
# This replaces zsh's built-in r, which repeats the last command (use !! or fc -e -).
if (( $+commands[mutagen] )); then
  unalias r 2>/dev/null
  function r {
    (( $# )) || { print -u2 "usage: r COMMAND [ARG...]"; return 2 }
    local root name dir=${PWD:A} home=${HOME:A} cmd
    root=$(git rev-parse --show-toplevel 2>/dev/null) || root=$dir
    [[ $dir == $home/* ]] || { print -u2 "r: run this from a project under $HOME"; return 1 }
    name=${${root:t}//[^A-Za-z0-9]/-}
    mutagen sync flush "$name" || {
      print -u2 "r: could not sync '$name', so nothing was run"
      return 1
    }
    # One argument is shell code. Several are a command and its exact arguments.
    if (( $# == 1 )); then cmd=$1; else cmd="${(j: :)${(@q)@}}"; fi
    # Use a remote terminal only when not piping, so piped output stays clean.
    local -a tty
    [[ -t 0 && -t 1 ]] && tty=(-t)
    ssh $tty "${R_HOST:-redhat}" "cd -- ${(q)dir#$home/} || exit; $cmd"
  }
fi

# Syntax highlighting has to load last.
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  file="${HOMEBREW_PREFIX:-/opt/homebrew}/share/$plugin/$plugin.zsh"
  [[ -r $file ]] && source "$file"
done
unset plugin file
