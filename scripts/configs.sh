#!/bin/bash
# Save the configs that setup.sh can change, and put them back in place.
#   save [NOTE]             save them all, with where each one belongs
#   list                    show the saves, newest first
#   show ID                 show what a save holds and where it goes
#   restore ID [NAME...]    put back everything, or only the names given
#
# Names: rex, rex-app, nvim, starship, claude, zsh.
# Saves are in ~/.local/share/dev-setup/backups (set DEV_SETUP_BACKUPS to change
# it). They stay out of this repo because configs can hold secrets.
#
# Each save has a manifest.tsv: name, kind, original path, link target. Kinds:
#   absent     nothing was there; restoring removes what is there now
#   copy       a file or folder, saved in files/NAME
#   link       a symlink; what it points to is not saved
#   link+copy  a symlink that setup writes through, so its content is saved too
#   settings   Rex app settings, saved in files/NAME
set -euo pipefail

rex_settings="$(cd "$(dirname "$0")" && pwd)/rex-settings.sh"
store="${DEV_SETUP_BACKUPS:-$HOME/.local/share/dev-setup/backups}"
names="rex rex-app nvim starship claude zsh"

die() { echo "$*" >&2; exit 1; }

path_of() {
  case "$1" in
    rex) echo .config/rex ;;
    nvim) echo .config/nvim ;;
    starship) echo .config/starship.toml ;;
    claude) echo .claude/settings.json ;;
    zsh) echo .zshrc ;;
  esac
}

latest() { ls -1 "$store" 2>/dev/null | sort | tail -1; }

save() {
  local note="$1" new last id name path src kind target
  umask 077
  mkdir -p "$store"
  # Hidden until it is complete, so that a failed save is never listed.
  new="$(mktemp -d "$store/.partial.XXXXXX")"
  mkdir "$new/files"
  for name in $names; do
    target=""
    if [[ "$name" == rex-app ]]; then
      "$rex_settings" export "$new/files/$name"
      printf '%s\t%s\t%s\t\n' "$name" settings "Rex app settings" >> "$new/manifest.tsv"
      continue
    fi
    path="$(path_of "$name")"
    src="$HOME/$path"
    if [[ -L "$src" ]]; then
      kind=link
      target="$(readlink "$src")"
      if [[ "$name" == claude || "$name" == zsh ]] && [[ -f "$src" ]]; then
        kind=link+copy
        cp -pL "$src" "$new/files/$name"
      fi
    elif [[ -e "$src" ]]; then
      kind=copy
      cp -Rp "$src" "$new/files/$name"
    else
      kind=absent
    fi
    printf '%s\t%s\t~/%s\t%s\n' "$name" "$kind" "$path" "$target" >> "$new/manifest.tsv"
  done

  last="$(latest)"
  if [[ -n "$last" ]] && diff -r -x note "$new" "$store/$last" >/dev/null 2>&1; then
    rm -rf "$new"
    echo "Already saved: $last"
    return
  fi
  echo "$note" > "$new/note"
  id="$(date +%Y%m%d-%H%M%S)"
  while [[ -e "$store/$id" ]]; do sleep 1; id="$(date +%Y%m%d-%H%M%S)"; done
  mv "$new" "$store/$id"
  echo "Saved your configs: $id (in $store)"
}

check_id() {
  [[ "$1" =~ ^[0-9]{8}-[0-9]{6}$ && -f "$store/$1/manifest.tsv" ]] ||
    die "No save called '$1'. To see them: $0 list"
}

show() {
  local name kind path target
  while IFS=$'\t' read -r name kind path target; do
    printf '%-9s %-10s %s%s\n' "$name" "$kind" "$path" "${target:+ -> $target}"
  done < "$store/$1/manifest.tsv"
}

restore_one() {
  local from="$1" name="$2" kind="$3" target="$4" dest staged
  if [[ "$kind" == settings ]]; then
    "$rex_settings" import "$from/files/$name"
    return
  fi
  dest="$HOME/$(path_of "$name")"
  mkdir -p "$(dirname "$dest")"
  # rm on a link removes only the link, not what it points to.
  case "$kind" in
    absent) rm -rf "$dest" ;;
    copy)
      # Copy first, so that a failed copy leaves the current config alone.
      staged="$(mktemp -d "$dest.restore.XXXXXX")"
      cp -Rp "$from/files/$name" "$staged/new"
      rm -rf "$dest"
      mv "$staged/new" "$dest"
      rmdir "$staged"
      ;;
    link | link+copy)
      rm -rf "$dest"
      ln -s "$target" "$dest"
      if [[ "$kind" == link+copy ]] && ! cmp -s "$from/files/$name" "$dest"; then
        cat "$from/files/$name" > "$dest"
      fi
      [[ -e "$dest" ]] || echo "Warning: $dest points to $target, which is missing" >&2
      ;;
    *) die "Unknown kind '$kind' in $from/manifest.tsv" ;;
  esac
  echo "Restored: $dest ($kind)"
}

restore() {
  local id="$1" name kind path target wanted
  shift
  for wanted in "$@"; do
    [[ " $names " == *" $wanted "* ]] || die "Unknown name '$wanted'. Names: $names"
  done
  # So that a restore can be undone.
  save "before restoring $id"
  while IFS=$'\t' read -r name kind path target <&3; do
    if [[ $# -eq 0 || " $* " == *" $name "* ]]; then
      restore_one "$store/$id" "$name" "$kind" "$target"
    fi
  done 3< "$store/$id/manifest.tsv"
}

case "${1:-}" in
  save) save "${2:-saved by hand}" ;;
  list)
    [[ -n "$(latest)" ]] || die "No saves yet."
    ls -1 "$store" | sort -r | while read -r id; do
      echo "$id  $(cat "$store/$id/note")"
    done
    ;;
  show) check_id "${2:-}"; show "$2" ;;
  restore) check_id "${2:-}"; shift; restore "$@" ;;
  *) echo "Usage: $0 save [NOTE] | list | show ID | restore ID [NAME...]" >&2; exit 2 ;;
esac
