#!/bin/bash
# Save or restore the Rex app settings (theme, font, appearance).
#   save          copy this Mac's Rex settings into the repo
#   apply         write the repo's settings to this Mac, replacing its values
#   apply-if-new  apply only when Rex has no theme settings yet
set -euo pipefail

file="$(cd "$(dirname "$0")/.." && pwd)/config/rex/app-settings.plist"
file="${REX_SETTINGS_FILE:-$file}"
domain="${REX_PREFS_DOMAIN:-com.superlogical.rex}"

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
  apply-if-new)
    if defaults read "$domain" Workspace.darkThemeID >/dev/null 2>&1 ||
       defaults read "$domain" Workspace.customThemes >/dev/null 2>&1; then
      echo "Rex already has settings; leaving them. To replace: scripts/rex-settings.sh apply"
    else
      apply
    fi
    ;;
  *) echo "Usage: $0 save|apply|apply-if-new" >&2; exit 2 ;;
esac
