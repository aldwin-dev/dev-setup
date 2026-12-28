#!/bin/bash
# Set up a macOS development machine. Safe to run again.
set -euo pipefail

repo="$(cd "$(dirname "$0")" && pwd)"
[[ "$(uname -s)" == Darwin ]] || { echo "This script is for macOS." >&2; exit 1; }

step() { printf '\n==> %s\n' "$*"; }

# Symlink $2 to $1, moving anything already there to a dated backup.
link() {
  local src="$1" dest="$2"
  if [[ -L "$dest" && "$(readlink "$dest")" == "$src" ]]; then
    echo "Already linked: $dest"
    return
  fi
  mkdir -p "$(dirname "$dest")"
  if [[ -e "$dest" || -L "$dest" ]]; then
    local backup
    backup="$dest.backup-$(date +%Y%m%d-%H%M%S)"
    mv "$dest" "$backup"
    echo "Backed up: $backup"
  fi
  ln -s "$src" "$dest"
  echo "Linked: $dest"
}

# Merge the tracked Claude Code settings into the user's file. Not a symlink,
# because Claude Code and Rex also write to that file.
merge_claude_settings() {
  local dest="$HOME/.claude/settings.json" merged
  mkdir -p "$HOME/.claude"
  [[ -s "$dest" ]] || echo '{}' > "$dest"
  merged="$(jq -s '.[0] * .[1]' "$dest" "$repo/config/claude/settings.json")"
  printf '%s\n' "$merged" > "$dest"
  echo "Updated: $dest"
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

step "Rex"
install_rex
link "$repo/config/rex" "$HOME/.config/rex"
"$repo/scripts/rex-settings.sh" apply-if-new

step "rexdiff"
brew tap rednafi/rexdiff https://github.com/rednafi/rexdiff
brew trust --cask rednafi/rexdiff/rexdiff
brew install --cask rednafi/rexdiff/rexdiff
rexdiff install

step "Mutagen"
brew tap mutagen-io/mutagen
brew trust --formula mutagen-io/mutagen/mutagen
brew install mutagen-io/mutagen/mutagen

step "Neovim"
link "$repo/config/nvim" "$HOME/.config/nvim"

step "Starship"
link "$repo/config/starship/starship.toml" "$HOME/.config/starship.toml"

step "Claude Code settings"
merge_claude_settings

step "Zsh"
line="source \"$repo/config/zsh/dev-setup.zsh\""
if grep -qxF "$line" "$HOME/.zshrc" 2>/dev/null; then
  echo "Already in ~/.zshrc"
else
  printf '\n%s\n' "$line" >> "$HOME/.zshrc"
  echo "Added to ~/.zshrc"
fi

step "Done. Open a new terminal tab to load the changes."
