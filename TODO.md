# To do

What's left to do. `INSTALLS.md` records what is installed and how.

## macOS setup

- [x] Run `setup.sh` on this Mac
- [ ] Pick JetBrainsMono Nerd Font in Rex, then run `scripts/rex-settings.sh save`
- [x] Add to `Brewfile`: `fd`, `ripgrep`
- [ ] Add to `Brewfile`: Firefox, Claude desktop app
- [ ] Add to `setup.sh`: Claude Code and the `asd-ste100` skill
- [ ] Set the Git name and email in `~/.gitconfig`, and decide how to track that file
- [ ] Decide how the script should handle SSH keys (new key per machine, never committed)
- [x] Replace the starter Neovim config with a real one
- [ ] Decide whether to remove kitty and its broken `~/.config/kitty` link

## Linux remote machine

Goal: the same shell, Neovim and Starship setup on the remote machine.
Likely approach: Ansible, run from the Mac over SSH.
Status: playbook on hold (2026-12-27).

Known so far:

- Red Hat Enterprise Linux 9, reached over SSH, with `sudo` access
- EPEL 9 has bat, fd-find, fzf, git-delta, ripgrep and both zsh plugins
- EPEL's Neovim is too old (0.8.0), and it has no Starship or eza. Use the
  official GitHub releases for those three. The Linux builds of Neovim 0.13.0,
  Starship 1.28.1 and eza 0.23.5 should run on RHEL 9 (checked their glibc needs,
  not run there).

- [x] Note the distro and version, and whether the user has `sudo`
- [ ] Note the CPU type (`uname -m`)
- [ ] Keep hostnames and IP addresses out of this repo
- [ ] Decide the split: Ansible for Linux only, or for both with `setup.sh` as
      the Mac bootstrap
- [ ] Write a playbook that installs zsh, Neovim, Starship, the zsh plugins and
      the command-line tools
- [x] Check package versions for RHEL 9
- [ ] Install basedpyright and ruff there for Neovim's Python support
- [ ] Link the shared configs: `config/nvim`, `config/starship`, `config/zsh`
- [ ] Make `config/zsh/dev-setup.zsh` work on Linux (it only looks for plugins
      under the Homebrew folder)
- [ ] Decide whether to install the Rex server there (Rex on Linux is server only)
- [ ] Try it on a throwaway VM or container before the real machine

## Later

- [ ] Test the full setup on a fresh macOS install or VM
