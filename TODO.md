# To do

What's left to do. `INSTALLS.md` records what is installed and how.

## macOS setup

- [ ] Run `setup.sh` on this Mac (so far only tested with Homebrew stubbed out)
- [ ] Pick JetBrainsMono Nerd Font in Rex, then run `scripts/rex-settings.sh save`
- [ ] Add to `Brewfile`: `fd`, `ripgrep`, Firefox, Claude desktop app
- [ ] Add to `setup.sh`: Claude Code and the `asd-ste100` skill
- [ ] Set the Git name and email in `~/.gitconfig`, and decide how to track that file
- [ ] Decide how the script should handle SSH keys (new key per machine, never committed)
- [ ] Replace the starter Neovim config with a real one
- [ ] Decide whether to remove kitty and its broken `~/.config/kitty` link

## Linux remote machine

Goal: the same shell, Neovim and Starship setup on the remote machine.
Likely approach: Ansible, run from the Mac over SSH.

- [ ] Note the distro and version, CPU type, and whether the user has `sudo`
      (keep hostnames and IP addresses out of this repo)
- [ ] Decide the split: Ansible for Linux only, or for both with `setup.sh` as
      the Mac bootstrap
- [ ] Write a playbook that installs zsh, Neovim, Starship, the zsh plugins and
      the command-line tools
- [ ] Check package versions: distro packages can be old, especially Neovim
- [ ] Link the shared configs: `config/nvim`, `config/starship`, `config/zsh`
- [ ] Make `config/zsh/dev-setup.zsh` work on Linux (it only looks for plugins
      under the Homebrew folder)
- [ ] Decide whether to install the Rex server there (Rex on Linux is server only)
- [ ] Try it on a throwaway VM or container before the real machine

## Later

- [ ] Test the full setup on a fresh macOS install or VM
