# nix-config

Personal configuration. Run the commands from this checkout as the target user.
Start with Nix, flakes and the Nix CLI enabled. The private `mysecrets` input
requires GitHub SSH access before the managed SSH configuration exists.

Before activating, move any existing `~/.gitconfig` aside and merge the
settings you want into `~/.config/git/local.gitconfig`. Activation stops
if the old path exists and leaves existing backups untouched.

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
`/etc/krb5.conf`. Activate the work Mac first so agenix supplies the current keytab. When
upgrading an existing machine, rerun `just orb-bootstrap` to install kstart.
The Debian user timer checks on startup and every 30 minutes. It leaves
tickets with at least three hours remaining alone, tries renewal first,
then uses the mounted keytab to acquire a fresh ticket if necessary.
Verify with `klist -s` and `systemctl --user status kinit-refresh.timer`.

After a password change, replace `kinit-work.keytab.age` for the two work
Mac recipients, update the mysecrets input and activate the Mac, then run
`just orb-sync`. The timer identifies a replacement by the locked ciphertext
digest. An authentication rejection pauses keytab logins immediately.
Unclassified failures pause after three attempts. Network failures retry
on the next timer tick. To recover manually
run `kinit-work` inside Debian. After replacing the keytab, run
`systemctl --user start kinit-refresh.service` to check immediately.

Debian supplies Zsh, Nix and the native compiler. Home Manager supplies
shell configuration and CLI tools. mise installs Go, Node and agent CLIs.
After pushing changes, run `just orb-sync` on the Mac to fast-forward the
Linux checkout and run `just sync`. For local edits run `just sync` in the
Linux checkout directly. Run `just orb-doctor` on the Mac to check the mount,
login and non-interactive shells, ticket, timer and Atuin tunnel.

## First Linux activation on other hosts

Use the `dev` account with home directory `/home/dev`.

```sh
nix build ".#homeConfigurations.dev@$(uname -m)-linux.activationPackage"
./result/activate
```

## After activation

Open a fresh login shell and run `just tools`. Later, `just sync` applies
the configuration and installs missing mise tools. Upgrades are separate.
Go 1.27 comes from mise on all targets. Run `just --list` for maintenance
commands.

On work hosts, verify the SSH host key with `ssh devbox true` first.
Home Manager owns the Atuin config and SSH tunnel (launchd on port 18889,
systemd on port 18888). Back up unmanaged Atuin config files before the
first switch. Keep the data directories intact. On a new machine sign in
with `atuin login` and verify with `atuin sync`.

Run `just skills` to install missing public Codex skills via npx, or
`just skills-up` to refresh the sources in `home/base/skills.txt`.
These commands follow upstream repositories. Activation never runs them.
Private and local skills are managed separately.
