#!/usr/bin/env bash
set -euo pipefail

# Run inside a fresh OrbStack Debian machine as its default user.
[[ $(hostname -s) == orb-dev && $(id -un) == user && $HOME == /home/user ]]
cd "$HOME"
sudo apt-get update
sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y \
  ca-certificates curl git openssh-client sudo zsh locales build-essential \
  pkg-config libssl-dev xz-utils unzip nix-bin nix-setup-systemd krb5-user kstart

# macOS agenix uses an absolute /run/agenix.d/<generation> symlink.
echo 'L /run/agenix.d - - - - /mnt/mac/run/agenix.d' | sudo tee /etc/tmpfiles.d/orb-work.conf >/dev/null
sudo systemd-tmpfiles --create /etc/tmpfiles.d/orb-work.conf
for file in /mnt/mac/run/agenix/{git-work.gitconfig,ssh-work.conf,kinit-work.env,kinit-work.keytab,go-work.env,mise-work.toml} /mnt/mac/etc/krb5.conf; do
  if [[ ! -r "$file" ]]; then
    echo "Missing work Mac configuration: $file" >&2
    exit 1
  fi
done
sudo usermod -aG nix-users -s /usr/bin/zsh user
features='experimental-features = nix-command flakes'
if ! grep -Fxq "$features" /etc/nix/nix.conf; then
  echo "$features" | sudo tee -a /etc/nix/nix.conf
fi
sudo systemctl enable --now nix-daemon.service

# https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints
mkdir -p .ssh code
if ! ssh-keygen -F github.com >/dev/null 2>&1; then
  echo 'github.com ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl' >> .ssh/known_hosts
fi
if [[ ! -d code/nix-config/.git ]]; then
  git clone git@github.com:maolonglong/nix-config.git code/nix-config
fi
