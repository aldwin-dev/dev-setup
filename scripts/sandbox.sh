#!/bin/bash
# Try setup.sh in a throwaway home folder. This Mac's own settings can't change:
# macOS blocks the network, and blocks writes outside the temporary folders.
#   sandbox.sh clean     [setup.sh options]   an empty home folder
#   sandbox.sh existing  [setup.sh options]   one with conflicting settings
#   sandbox.sh restore                        existing, replaced by setup, then
#                                             restored and compared
#
# Homebrew, rexdiff and the Rex download are fakes that only print what they
# would do, so this tests the settings, not the installs. It uses the tools
# already on this Mac.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
kind="${1:-}"
[[ "$kind" == clean || "$kind" == existing || "$kind" == restore ]] ||
  { echo "Usage: $0 clean|existing|restore [setup.sh options]" >&2; exit 2; }
shift

# The real path, because the write rule below doesn't follow symlinks.
box="$(cd "$(mktemp -d)" && pwd -P)"
home="$box/home"
domain="dev-setup.sandbox.$$"
# Deleting the settings leaves an empty file, so remove that too.
trap 'defaults delete "$domain" >/dev/null 2>&1 || true
  rm -f "$HOME/Library/Preferences/$domain.plist"' EXIT
mkdir -p "$home" "$box/bin" "$box/tmp"

# A copy, because setup links to the repo and tools may write through the links.
mkdir "$box/dev-setup"
(cd "$repo" && tar -cf - --exclude .git .) | tar -xf - -C "$box/dev-setup"

for tool in brew rexdiff; do
  printf '#!/bin/bash\necho "[not run] %s $*"\n' "$tool" > "$box/bin/$tool"
done
cat > "$box/bin/curl" <<'STUB'
#!/bin/bash
echo "The sandbox can't download anything: curl $*" >&2
exit 1
STUB
chmod +x "$box/bin/"*

if [[ "$kind" != clean ]]; then
  mkdir -p "$home/.config/nvim" "$home/.config/rex" "$home/.claude"
  echo 'vim.o.number = false -- mine' > "$home/.config/nvim/init.lua"
  echo '-- my rex config' > "$home/.config/rex/init.lua"
  echo 'format = "mine> "' > "$home/.config/starship.toml"
  echo '{"model": "opus", "attribution": {"commit": "By me"}}' > "$home/.claude/settings.json"
  cat > "$home/.zshrc" <<'RC'
export EDITOR=nano
alias ls='ls -G'
alias gs='git status'
PROMPT='mine> '
RC
  defaults write "$domain" Workspace.darkThemeID mine
fi

rules="(version 1)(allow default)(deny network*)(deny file-write*)
(allow file-write* (subpath \"$box\") (subpath \"/dev\")
  (subpath \"/private/tmp\") (subpath \"/private/var/tmp\") (subpath \"/private/var/folders\"))"
run() {
  env -i HOME="$home" USER="$USER" TERM="${TERM:-dumb}" TMPDIR="$box/tmp" \
    PATH="$box/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin" \
    REX_PREFS_DOMAIN="$domain" \
    sandbox-exec -p "$rules" /bin/bash "$box/dev-setup/$1" "${@:2}"
}

status=0
if [[ "$kind" == restore ]]; then
  cp -Rp "$home" "$box/before"
  defaults export "$domain" "$box/before.plist"
  run setup.sh --conflicts=repo
  printf '\n==> Restoring\n'
  id="$(ls "$home/.local/share/dev-setup/backups")"
  run scripts/configs.sh restore "$id"
  defaults export "$domain" "$box/after.plist"
  if diff -r -x .local "$box/before" "$home" && cmp "$box/before.plist" "$box/after.plist"
  then echo "PASS: everything is back as it was"
  else echo "FAIL: the differences are above"; status=1; fi
else
  run setup.sh "$@" || status=$?
fi

printf '\n==> Sandbox result (exit %s)\n' "$status"
echo "Home folder: $home"
echo "Rex app settings: $(REX_PREFS_DOMAIN="$domain" "$repo/scripts/rex-settings.sh" status)"
echo "To look around: HOME=$home zsh"
echo "To delete it:   rm -rf $box"
exit "$status"
