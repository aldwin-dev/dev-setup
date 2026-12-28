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
(( $+commands[starship] )) && eval "$(starship init zsh)"

# Syntax highlighting has to load last.
for plugin in zsh-autosuggestions zsh-syntax-highlighting; do
  file="${HOMEBREW_PREFIX:-/opt/homebrew}/share/$plugin/$plugin.zsh"
  [[ -r $file ]] && source "$file"
done
unset plugin file
