#!/bin/bash
# Set up a macOS development machine. Safe to run again.
#
#   setup.sh                    ask about each setting that conflicts with yours
#   setup.sh --conflicts=repo   use dev-setup's version of all of them
#   setup.sh --conflicts=mine   keep your version of all of them
#
# Without a terminal to ask in, it keeps yours. It saves your configs before it
# changes them; scripts/configs.sh restores them.
set -euo pipefail

conflicts=ask
for arg in "$@"; do
  case "$arg" in
    --conflicts=ask | --conflicts=repo | --conflicts=mine) conflicts="${arg#*=}" ;;
    *) echo "Usage: $0 [--conflicts=ask|repo|mine]" >&2; exit 2 ;;
  esac
done
[[ "$conflicts" != ask || -t 0 ]] || conflicts=mine

repo="$(cd "$(dirname "$0")" && pwd)"
[[ "$(uname -s)" == Darwin ]] || { echo "This script is for macOS." >&2; exit 1; }

step() { printf '\n==> %s\n' "$*"; }

# Set $choice to "repo" or "mine" for the conflict named $1. The other arguments
# are a command that shows the difference.
choose() {
  local title="$1" reply
  shift
  choice="$conflicts"
  if [[ "$choice" == ask ]]; then
    printf '\nYou already have different settings: %s\n' "$title"
  fi
  while [[ "$choice" == ask ]]; do
    read -r -p "  [k]eep yours, [u]se dev-setup's, or show the [d]ifference? " reply ||
      { echo "No answer; stopping before any change." >&2; exit 1; }
    case "$reply" in
      k | K) choice=mine ;;
      u | U) choice=repo ;;
      d | D) "$@" || true ;;
    esac
  done
  if [[ "$choice" == mine ]]; then echo "Keeping yours: $title"
  else echo "Using dev-setup's: $title"; fi
}

# Set $choice for a config that would be linked from $2 to $3.
choose_link() {
  local title="$1" src="$2" dest="$3"
  choice=repo
  # Nothing there, a broken link, or the same content: no conflict.
  [[ -e "$dest" ]] || return 0
  diff -rq "$dest" "$src" >/dev/null 2>&1 && return 0
  choose "$title" diff -ru "$dest" "$src"
}

# Symlink $2 to $1, replacing anything already there. configs.sh has saved it.
link() {
  local src="$1" dest="$2"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "Already linked: $dest"
    return
  fi
  mkdir -p "$(dirname "$dest")"
  rm -rf "$dest"
  ln -s "$src" "$dest"
  echo "Linked: $dest"
}

claude_settings="$HOME/.claude/settings.json"

# Print the user's Claude Code settings that dev-setup would change, one per line.
claude_conflicts() {
  jq -rn --slurpfile mine "$claude_settings" \
    --slurpfile repo "$repo/config/claude/settings.json" '
    $repo[0] | paths(type != "object") as $p | getpath($p) as $new
    | (try ($mine[0] | getpath($p)) catch null) as $old
    | select($old != null and $old != $new)
    | "  \($p | join(".")): yours \($old | tojson), dev-setup \($new | tojson)"'
}

# Merge the tracked Claude Code settings into the user's file. $1 says whose
# value wins. Not a symlink, because Claude Code and Rex also write to that file.
merge_claude_settings() {
  local dest="$claude_settings" order='.[0] * .[1]' merged
  [[ "$1" == repo ]] || order='.[1] * .[0]'
  mkdir -p "$HOME/.claude"
  [[ -s "$dest" ]] || echo '{}' > "$dest"
  merged="$(jq -s "$order" "$dest" "$repo/config/claude/settings.json")"
  printf '%s\n' "$merged" > "$dest"
  echo "Updated: $dest"
}

zshrc="$HOME/.zshrc"
zsh_line="source \"$repo/config/zsh/dev-setup.zsh\""
zsh_line_mine="DEV_SETUP_NO_PROMPT=1 $zsh_line"

# Print the lines of ~/.zshrc that set something dev-setup.zsh also sets.
zsh_conflicts() {
  grep -nE "^[[:space:]]*((export|typeset -x) +)?(EDITOR|GIT_PAGER|BAT_THEME|PROMPT|PS1|ZSH_THEME)=|^[[:space:]]*alias +(vim|ls|r)=|^[[:space:]]*(function +r([ ({]|\$)|r *\(\))|^[^#]*(powerlevel10k|oh-my-posh|prompt +pure)" "$zshrc"
}

# $1 says whose lines win: "repo" loads dev-setup's last, "mine" loads it first.
install_zsh() {
  if grep -qxF -e "$zsh_line" -e "$zsh_line_mine" "$zshrc" 2>/dev/null; then
    echo "Already in ~/.zshrc"
  elif [[ "$1" == repo ]]; then
    printf '\n%s\n' "$zsh_line" >> "$zshrc"
    echo "Added to the end of ~/.zshrc"
  else
    local old line="$zsh_line"
    # Leave the prompt alone only if they have their own.
    if zsh_conflicts | grep -E 'PROMPT=|PS1=|ZSH_THEME=|powerlevel10k|oh-my-posh|prompt +pure' >/dev/null; then
      line="$zsh_line_mine"
    fi
    old="$(cat "$zshrc")"
    printf '%s\n\n%s\n' "$line" "$old" > "$zshrc"
    echo "Added to the start of ~/.zshrc, so your settings win"
  fi
}

install_rex() {
  if [[ -d /Applications/Rex.app ]]; then
    echo "Rex is already installed"
    return
  fi
  local tmp status=0
  tmp="$(mktemp -d)"
  curl -fL --retry 3 -o "$tmp/rex.dmg" \
    https://blob.superlogical.com/download/rex-app/stable/latest.dmg
  mkdir "$tmp/mnt"
  hdiutil attach -quiet -nobrowse -readonly -mountpoint "$tmp/mnt" "$tmp/rex.dmg"
  { codesign --verify --deep --strict "$tmp/mnt/Rex.app" &&
    ditto "$tmp/mnt/Rex.app" /Applications/Rex.app; } || status=$?
  hdiutil detach -quiet "$tmp/mnt"
  rm -f "$tmp/rex.dmg"
  return "$status"
}

# Ask everything first, so that nothing changes until every answer is in and the
# long installs run unattended.
step "Existing settings"
choose_link "Rex config (~/.config/rex)" "$repo/config/rex" "$HOME/.config/rex"
rex_choice="$choice"

choice=repo
rex_status="$("$repo/scripts/rex-settings.sh" status)"
if [[ "$rex_status" == different ]]; then
  choose "Rex theme, font and appearance" "$repo/scripts/rex-settings.sh" diff
fi
rex_app_choice="$choice"

choose_link "Neovim (~/.config/nvim)" "$repo/config/nvim" "$HOME/.config/nvim"
nvim_choice="$choice"

choose_link "Starship (~/.config/starship.toml)" \
  "$repo/config/starship/starship.toml" "$HOME/.config/starship.toml"
starship_choice="$choice"

choice=repo
if [[ -s "$claude_settings" ]]; then
  found="$(claude_conflicts)" ||
    { echo "Can't read $claude_settings. Fix it, then run this again." >&2; exit 1; }
  [[ -z "$found" ]] || choose "Claude Code (~/.claude/settings.json)" echo "$found"
fi
claude_choice="$choice"

choice=repo
if ! grep -qxF -e "$zsh_line" -e "$zsh_line_mine" "$zshrc" 2>/dev/null &&
  zsh_conflicts >/dev/null 2>&1; then
  choose "Zsh (these lines of ~/.zshrc)" zsh_conflicts
fi
zsh_choice="$choice"
echo "Checked."

step "Saving your current configs"
"$repo/scripts/configs.sh" save "before setup"
echo "To undo setup's config changes: $repo/scripts/configs.sh list, then restore ID"

step "Homebrew"
if ! command -v brew >/dev/null; then
  for b in /opt/homebrew/bin/brew /usr/local/bin/brew; do
    if [[ -x "$b" ]]; then eval "$("$b" shellenv)"; break; fi
  done
fi
if ! command -v brew >/dev/null; then
  installer="$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  /bin/bash -c "$installer"
  if [[ -x /opt/homebrew/bin/brew ]]; then b=/opt/homebrew/bin/brew; else b=/usr/local/bin/brew; fi
  eval "$("$b" shellenv)"
fi

step "Packages"
brew bundle --file="$repo/Brewfile"

step "Secret check for commits to this repo"
if [[ -e "$repo/.git" ]]; then
  git -C "$repo" config core.hooksPath .githooks
  echo "On: .githooks/pre-commit"
else
  echo "Skipped: not a Git checkout"
fi

step "Rex"
install_rex
[[ "$rex_choice" == mine ]] || link "$repo/config/rex" "$HOME/.config/rex"
if [[ "$rex_app_choice" == repo && "$rex_status" != same ]]; then
  "$repo/scripts/rex-settings.sh" apply-unsaved
fi

step "rexdiff"
brew tap rednafi/rexdiff https://github.com/rednafi/rexdiff
brew trust --cask rednafi/rexdiff/rexdiff
brew install --cask rednafi/rexdiff/rexdiff
if [[ "$rex_choice" == mine ]]; then
  echo "You kept your Rex config, so it is unchanged. To add the diff pane: rexdiff install"
else
  rexdiff install
fi

step "Mutagen"
brew tap mutagen-io/mutagen
brew trust --formula mutagen-io/mutagen/mutagen
brew install mutagen-io/mutagen/mutagen

step "Neovim"
[[ "$nvim_choice" == mine ]] || link "$repo/config/nvim" "$HOME/.config/nvim"

step "Starship"
[[ "$starship_choice" == mine ]] ||
  link "$repo/config/starship/starship.toml" "$HOME/.config/starship.toml"

step "Claude Code settings"
merge_claude_settings "$claude_choice"

step "Zsh"
install_zsh "$zsh_choice"

step "Done. Open a new terminal tab to load the changes."
