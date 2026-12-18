# nix-config

Personal configuration. Run the commands from this checkout as the target user.
Start with Nix, flakes and the Nix CLI enabled. The private `mysecrets` input
requires GitHub SSH access before the managed SSH configuration exists.

## First Mac activation

Install the Xcode Command Line Tools and Homebrew first. Register the Mac's
SSH host public key in `nix-secrets` and re-encrypt its secrets before deploying.
The locked input must include that change. Back up existing dotfiles and
review unmanaged Homebrew apps first because activation runs Brew cleanup with zap.

Build as the user who can fetch the private input. The built system supplies
`darwin-rebuild` even on a Mac without an existing nix-darwin installation.

```sh
host=work-mbp # Select the matching darwinConfigurations entry.
nix build ".#darwinConfigurations.$host.system"
sudo ./result/sw/bin/darwin-rebuild switch --flake ".#$host"
```

On work Macs, initialize Kerberos with `kinit --keychain` in the login session.

## OrbStack on Apple Silicon

From a work Mac with OrbStack and a GitHub SSH agent, run `just orb-create`.
This creates a trusted Debian 13 arm64 machine named `orb-dev` with the
default user `user`. OrbStack shares Mac files and forwards the SSH agent.
The bootstrap clones the published repository into `/home/user/code/nix-config`.
Use `just orb-bootstrap` to retry initialization on an existing machine.

Enter with `ssh orb-dev@orb` and keep Linux projects under `~/code`.
Git, SSH, Go and mise use the Mac's agenix files through the OrbStack
mount. The work Mac must have an active agenix generation and a readable
`/etc/krb5.conf`. Run `just orb-bootstrap` once when upgrading an existing
machine to this work profile, before using `just orb-sync`.

Run `kinit-work` inside Debian and enter the password locally. Verify with
`klist -s`. Debian keeps its own ticket cache. The user timer runs
`kinit -R` hourly while the cache is valid. The KDC decides whether to
grant the requested seven-day renewal window. Repeat `kinit-work` after
expiry or if the KDC disallows renewal.

Debian supplies Zsh, Nix and the native compiler. Home Manager supplies
shell configuration and CLI tools. mise installs Go, Node and agent CLIs.
After pushing changes, run `just orb-sync` on the Mac to fast-forward the
Linux checkout and run `just sync`. For local edits run `just sync` in the
Linux checkout directly.

## First Linux activation on other hosts

Use the `dev` account with home directory `/home/dev`.

```sh
nix build ".#homeConfigurations.dev@$(uname -m)-linux.activationPackage"
./result/activate
```

## After activation

Open a fresh login shell and run `just tools`. Later, `just sync` applies
the configuration and installs missing mise tools. Upgrades are separate.
Run `just --list` for maintenance commands.
