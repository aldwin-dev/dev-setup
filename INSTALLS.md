# Install log

Goal: one script that takes a fresh Mac to a working development setup.
This file tracks what that script needs to cover.

Reference machine: Apple silicon (arm64), macOS 26.7.4. Last updated 2026-12-27.

## Installed

| What | How it was installed | Notes |
|---|---|---|
| Xcode Command Line Tools | Not recorded | Provides `git`; script can use `xcode-select --install` |
| Homebrew | Not recorded | In `/opt/homebrew` |
| Neovim 0.13.0 | Homebrew (`neovim`) | |
| fd, ripgrep | Homebrew (`fd`, `ripgrep`) | |
| gitleaks 8.30.1 | `brew install gitleaks` | Checks commits to this repo for secrets |
| Starship, eza, bat, delta, fzf, zsh plugins, JetBrainsMono Nerd Font | `Brewfile` | |
| basedpyright, ruff | `brew install basedpyright ruff` | Python support in Neovim |
| GitHub CLI (`gh`) 2.108.0 | `brew install gh` | Creates GitHub repos from the terminal. Reference machine only; not in `setup.sh` |
| Claude Code | `curl -fsSL https://claude.ai/install.sh \| bash` | Installs to `~/.local/bin` |
| Claude Code skill `asd-ste100` 0.4.1 | `git clone https://github.com/danyuchn/asd-ste100-skill ~/.claude/skills/asd-ste100` | Commit `d0840dc`; available in every project |
| Rex 1.0.2 | Not recorded | **Terminal of choice.** In `/Applications` |
| rexdiff 0.8.0 | `brew tap rednafi/rexdiff https://github.com/rednafi/rexdiff`, `brew trust --cask rednafi/rexdiff/rexdiff`, `brew install --cask rednafi/rexdiff/rexdiff`, `rexdiff install` | Diff review pane for Rex; Shift+Cmd+R toggles it |
| Claude desktop app | Not recorded | In `/Applications` |
| Firefox | Not recorded | In `/Applications` |

## Configured

- SSH key: `ssh-keygen` (ed25519), with the public key added to GitHub.
  Generate a new key on each machine; never commit one.
- Dotfiles: `git clone git@github.com:aldwin-dev/dotfiles.git` into `~/src/dotfiles`
- `~/.zshrc`: `ll` alias, and `~/.local/bin` on `PATH`

## In setup.sh (installed and linked on the reference machine)

- Homebrew, then everything in `Brewfile`: neovim, starship, zsh-autosuggestions,
  zsh-syntax-highlighting, eza, bat, git-delta, fzf, fd, ripgrep, gitleaks,
  basedpyright, ruff, JetBrainsMono Nerd Font
- Secret check: `core.hooksPath` is set to `.githooks`, so gitleaks checks every
  commit to this repo
- Rex, from its official DMG (there is no Homebrew cask)
- rexdiff, from its own Homebrew tap. Settings: `config/rex/rexdiff.lua`. `rexdiff install`
  generates `config/rex/rexdiff_toggle.lua`, which is not tracked
- Mutagen, for syncing a project to the Linux remote: `brew tap mutagen-io/mutagen`,
  `brew trust --formula mutagen-io/mutagen/mutagen`,
  `brew install mutagen-io/mutagen/mutagen`. Added 2026-12-28; not yet installed on
  the reference machine
- Tracked configs, linked into `~/.config`:
  - Rex: `config/rex/init.lua` (Ctrl+F, then an arrow key, switches panes; Ctrl+F, then C, creates a session; Ctrl+F, then % or ", splits the pane; Ctrl+F, then Shift+Left or Shift+Up, splits to the left or above; Ctrl+F, then |, adds a full-height pane to the right of the column; Ctrl+F, then R, renames the pane; Ctrl+F, then $, renames the session; Ctrl+F, then S, opens a pop-up session picker; Ctrl+F, then [, enters copy mode; Ctrl+F, then Z, enters resize mode; Ctrl+F, then Return, zooms the pane or restores it; Ctrl+F, then =, evens out the splits; Cmd+P opens Go to Anything; the default Shift+Cmd+arrow splits are off)
  - Neovim: `config/nvim/` (Python support, Catppuccin Mocha, Telescope, Neo-tree;
    one file per plugin in `plugin/`)
  - Starship: `config/starship/starship.toml`, a two-line minimal prompt
- Claude Code settings: `config/claude/settings.json`, merged into
  `~/.claude/settings.json` (not linked, because Claude Code and Rex also write to
  that file). Turns off the Claude attribution lines in commits and pull requests
- Zsh: `~/.zshrc` sources `config/zsh/dev-setup.zsh`
  - `r COMMAND` syncs the current project, then runs the command in the same folder
    on the remote. It replaces zsh's built-in `r`. It needs a `redhat` entry in
    `~/.ssh/config` (kept out of this repo) and one sync per project, for example:
    `mutagen sync create --name=proj --ignore-vcs ~/src/proj redhat:~/src/proj`

Rex theme, font and appearance are app settings, stored in
`config/rex/app-settings.plist`. After changing them in Rex, run
`scripts/rex-settings.sh save`. Setup asks before it replaces different ones.

## Machines that already have settings

`setup.sh` first looks for settings that conflict with this repo's: Rex config, Rex
theme and font, Neovim, Starship, Claude Code and `~/.zshrc`. For each one it asks
whether to keep yours, use dev-setup's, or show the difference. Nothing changes until
every question is answered.

Setup then saves all of these configs, with where each belongs, in
`~/.local/share/dev-setup/backups`, before it changes any of them:

- `scripts/configs.sh save` saves them by hand; `list` and `show ID` look at saves.
- `scripts/configs.sh restore ID` puts everything back in place. Add names to restore
  only some, for example `restore ID nvim zsh`. It saves the current configs first, so a
  restore can be undone too.
- If a config is a symlink, the link is saved, not the folder it points to.

Other options:

- `setup.sh --conflicts=repo` or `--conflicts=mine` answers all of them at once.
  Without a terminal to ask in, it keeps yours.
- Keeping your `~/.zshrc` lines loads dev-setup's Zsh file first, so that yours win.
- `scripts/sandbox.sh clean`, `existing` and `restore` try setup in a throwaway home
  folder; `restore` also checks that a restore puts everything back. Homebrew, rexdiff and downloads are faked there, so a real install on a
  fresh Mac is still untested.

## Not in setup.sh yet

- Claude Code and its `asd-ste100` skill, Claude desktop app, Firefox
- SSH key and `~/.gitconfig`

## Ruled out (leave out of the script)

- GitHub CLI (`gh`): used only on the reference machine (decided 2026-12-27).
- kitty: using Rex instead (decided 2026-12-27). Still on the reference machine:
  `/Applications/kitty.app` 0.51.1, installed with
  `curl -L https://sw.kovidgoyal.net/kitty/installer.sh | sh /dev/stdin`, and a
  broken `~/.config/kitty` symlink to `~/src/dotfiles/kitty`.
- Starship `jetpack` preset: tried 2026-12-27, dropped 2026-12-28. Disliked, and slower
  (about 38 ms per prompt, against 24 ms for the minimal prompt).

## Known issues

- `~/src/dotfiles` is missing on the reference machine, and the GitHub repo holds
  only a README. Configs are tracked in this repo instead.
