#!/bin/bash
# Save or restore the Rex app settings (theme, font, appearance).
#   save          copy this Mac's Rex settings into the repo
#   apply         write the repo's settings to this Mac, replacing its values.
#                 Backs up the old ones first, if any
#   status        print "new", "same" or "different"
#   diff          list the settings that differ
set -euo pipefail

file="$(cd "$(dirname "$0")/.." && pwd)/config/rex/app-settings.plist"
file="${REX_SETTINGS_FILE:-$file}"
domain="${REX_PREFS_DOMAIN:-com.superlogical.rex}"

has_settings() {
  defaults read "$domain" Workspace.darkThemeID >/dev/null 2>&1 ||
    defaults read "$domain" Workspace.customThemes >/dev/null 2>&1
}

# List the tracked settings whose value on this Mac is different.
differences() {
  defaults export "$domain" - | /usr/bin/python3 -I -c '
import plistlib, sys
mine = plistlib.loads(sys.stdin.buffer.read())
with open(sys.argv[1], "rb") as f:
    repo = plistlib.load(f)
def show(v):
    text = repr(v)
    return text if len(text) <= 70 else text[:67] + "..."
for key, value in sorted(repo.items()):
    if key not in mine or mine[key] != value:
        old = show(mine[key]) if key in mine else "not set"
        print(f"  {key}: yours {old}, dev-setup {show(value)}")
' "$file"
}

apply() {
  if has_settings; then
    local backup
    backup="$HOME/.config/rex-app-settings.backup-$(date +%Y%m%d-%H%M%S).plist"
    mkdir -p "$HOME/.config"
    defaults export "$domain" "$backup"
    echo "Backed up: $backup"
  fi
  # One key at a time, so settings that aren't tracked are left alone.
  /usr/bin/python3 -I - "$file" "$domain" <<'PY'
import plistlib, re, subprocess, sys
with open(sys.argv[1], "rb") as f:
    settings = plistlib.load(f)
for key, value in settings.items():
    xml = plistlib.dumps(value).decode()
    fragment = re.search(r"<plist[^>]*>(.*)</plist>", xml, re.S).group(1).strip()
    subprocess.run(["defaults", "write", sys.argv[2], key, fragment], check=True)
print(f"Applied {len(settings)} Rex settings. Quit and reopen Rex to see them.")
PY
}

case "${1:-}" in
  save)
    tmp="$(mktemp)"
    trap 'rm -f "$tmp"' EXIT
    defaults export "$domain" "$tmp"
    /usr/bin/python3 -I - "$tmp" "$file" <<'PY'
import plistlib, sys
# Session state and machine-specific values, not preferences.
SKIP = {"lastFocusedSession", "launchKeyboardLayoutID", "programActivitySeen",
        "activityGroupingResetToPriority"}
with open(sys.argv[1], "rb") as f:
    prefs = plistlib.load(f)
kept = {k: v for k, v in prefs.items()
        if k.startswith("Workspace.") and k.split(".", 1)[1] not in SKIP}
if not kept:
    sys.exit("No Rex settings found; nothing saved.")
with open(sys.argv[2], "wb") as f:
    plistlib.dump(kept, f)
print("Saved: " + ", ".join(sorted(kept)))
PY
    ;;
  apply) apply ;;
  status)
    if ! has_settings; then echo new
    elif [[ -z "$(differences)" ]]; then echo same
    else echo different; fi
    ;;
  diff) differences ;;
  *) echo "Usage: $0 save|apply|status|diff" >&2; exit 2 ;;
esac
