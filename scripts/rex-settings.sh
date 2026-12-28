#!/bin/bash
# Save or restore the Rex app settings (theme, font, appearance).
#   save          copy this Mac's Rex settings into the repo
#   apply         write the repo's settings to this Mac, replacing its values.
#                 Saves the old ones first (see configs.sh)
#   apply-unsaved apply, without saving first; for setup.sh, which already has
#   export FILE   copy this Mac's settings to FILE; for configs.sh
#   import FILE   make this Mac's settings match FILE; for configs.sh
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

# Copy this Mac's Rex preferences to the file $1, even if there are none.
export_settings() {
  defaults export "$domain" - | /usr/bin/python3 -I -c "$keep"'
prefs = kept(plistlib.loads(sys.stdin.buffer.read()))
with open(sys.argv[1], "wb") as f:
    plistlib.dump(prefs, f)
' "$1"
}

# Make this Mac's Rex preferences match the file $1, removing any that it lacks.
import_settings() {
  local extra key
  extra="$(defaults export "$domain" - | /usr/bin/python3 -I -c "$keep"'
with open(sys.argv[1], "rb") as f:
    saved = plistlib.load(f)
for key in kept(plistlib.loads(sys.stdin.buffer.read())):
    if key not in saved:
        print(key)
' "$1")"
  while IFS= read -r key; do
    [[ -z "$key" ]] || defaults delete "$domain" "$key"
  done <<< "$extra"
  file="$1"
  apply
}

# Python shared by the two functions above: leaves out session state and
# machine-specific values, which are not preferences.
keep='
import plistlib, sys
SKIP = {"lastFocusedSession", "launchKeyboardLayoutID", "programActivitySeen",
        "activityGroupingResetToPriority"}
def kept(prefs):
    return {k: v for k, v in prefs.items()
            if k.startswith("Workspace.") and k.split(".", 1)[1] not in SKIP}
'

case "${1:-}" in
  save)
    has_settings || { echo "No Rex settings found; nothing saved." >&2; exit 1; }
    export_settings "$file"
    echo "Saved: $file"
    ;;
  apply)
    "$(dirname "$0")/configs.sh" save "before applying Rex settings"
    apply
    ;;
  apply-unsaved) apply ;;
  export) export_settings "$2" ;;
  import) import_settings "$2" ;;
  status)
    if ! has_settings; then echo new
    elif [[ -z "$(differences)" ]]; then echo same
    else echo different; fi
    ;;
  diff) differences ;;
  *) echo "Usage: $0 save|apply|apply-unsaved|status|diff|export FILE|import FILE" >&2; exit 2 ;;
esac
