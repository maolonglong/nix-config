set ignore-comments

alias b := build
alias c := check

local_os := os()
local_arch := arch()
local_system := if local_os == "macos" {
  if local_arch == "aarch64" { "aarch64-darwin" } else { "x86_64-darwin" }
} else {
  local_arch + "-linux"
}
local_hostname := `hostname -s`
default_host := if local_hostname == "chensl-mba" {
  "personal-mba"
} else if local_hostname == "CRWQCPJC7G" {
  "work-mbp"
} else if local_hostname == "F24PQGGXPJ" {
  "work-mini"
} else if local_hostname == "orb-dev" {
  "orb-dev"
} else if local_os == "linux" {
  "linux-dev-" + local_system
} else {
  ""
}

[private]
default:
  just --list

# Evaluate every Darwin and Linux target and run the flake's pre-commit hooks.
[group('verify')]
check:
  nix flake check --show-trace

# Evaluates a target and runs its invariant assertions without building.
[group('verify')]
eval target=default_host:
  #!/usr/bin/env bash
  set -euo pipefail
  target="{{target}}"
  if [[ -z "$target" ]]; then
    printf >&2 'error: unknown local host %s; pass a target explicitly (e.g. personal-mba, work-mbp, work-mini, linux-dev-x86_64-linux)\n' "{{local_hostname}}"
    exit 1
  fi
  case "$target" in
    dev@*) target="linux-dev-${target#dev@}" ;;
  esac
  nix eval ".#checks.{{local_system}}.${target}-eval.drvPath" --show-trace

[group('verify')]
fmt:
  nix fmt -- .

[group('system')]
[macos]
build host=default_host:
  #!/usr/bin/env bash
  set -euo pipefail
  if [[ -z "{{host}}" ]]; then
    printf >&2 'error: unknown local host %s; pass a host explicitly (e.g. personal-mba, work-mbp, work-mini)\n' "{{local_hostname}}"
    exit 1
  fi
  darwin-rebuild build --flake ".#{{host}}"

# Build, then list the package changes against the running system.
[group('system')]
[macos]
diff host=default_host: (build host)
  nix store diff-closures /run/current-system ./result

[group('system')]
[macos]
switch host=default_host:
  #!/usr/bin/env bash
  set -euo pipefail
  if [[ -z "{{host}}" ]]; then
    printf >&2 'error: unknown local host %s; pass a host explicitly (e.g. personal-mba, work-mbp, work-mini)\n' "{{local_hostname}}"
    exit 1
  fi
  expected=$(nix eval --raw ".#darwinConfigurations.{{host}}.config.networking.hostName")
  actual=$(scutil --get HostName 2>/dev/null || hostname -s)
  if [[ "$actual" != "$expected" ]]; then
    printf >&2 'error: refusing to switch %s on host %s (expected %s)\n' "{{host}}" "$actual" "$expected"
    exit 1
  fi
  just eval "{{host}}"
  nix build --no-link ".#darwinConfigurations.{{host}}.system"
  sudo darwin-rebuild switch --flake ".#{{host}}"

[group('system')]
[macos]
rollback:
  sudo darwin-rebuild --rollback

# Update Homebrew metadata and upgrade outdated formulae and casks.
[group('system')]
[macos]
brew-up:
  brew update
  brew upgrade

[group('system')]
[macos]
history:
  darwin-rebuild --list-generations

[group('system')]
[linux]
build target=default_host:
  #!/usr/bin/env bash
  set -euo pipefail
  target="{{target}}"
  case "$target" in
    linux-dev-*) target="dev@${target#linux-dev-}" ;;
  esac
  home-manager build --flake ".#${target}"

[group('system')]
[linux]
switch target=default_host:
  #!/usr/bin/env bash
  set -euo pipefail
  target="{{target}}"
  case "$target" in
    linux-dev-*) target="dev@${target#linux-dev-}" ;;
  esac
  just eval "$target"
  home-manager switch --flake ".#${target}"

[group('system')]
[linux]
history:
  home-manager generations

# Delete system generations older than 7 days, then collect garbage.
[group('system')]
[macos]
gc:
  sudo nix-collect-garbage --delete-older-than 7d
  nix-collect-garbage --delete-older-than 7d

# Delete user generations older than 7 days, then collect garbage.
[group('system')]
[linux]
gc:
  nix-collect-garbage --delete-older-than 7d

# Update all inputs, or only `input` when given.
[group('flake')]
up *input:
  nix flake update {{input}}

# Install missing tools without loading the current project's mise config.
[group('system')]
tools:
  mise -C "$HOME" install

# Upgrade tools requested by the global mise config.
[group('system')]
mise-up:
  mise -C "$HOME" upgrade --global

# Activate first so mise sees the new configuration.
[group('system')]
sync target=default_host: (switch target) tools

# Standalone fallback when private flake inputs are unavailable.
[group('verify')]
lint:
  #!/usr/bin/env bash
  set -eu
  status=0
  check_tool() {
    if command -v "$1" >/dev/null; then
      "$@" || status=1
    else
      echo "Unavailable: $1" >&2
      status=1
    fi
  }
  check_tool alejandra --check .
  check_tool deadnix --fail
  check_tool statix check
  check_tool typos
  git ls-files -z -- "*.toml" | xargs -0 taplo fmt --check || status=1
  check_tool gitleaks dir --redact
  exit "$status"

# Create the Debian machine and activate the published configuration.
[macos]
[group('orb')]
orb-create:
  orb create -a arm64 -u user debian:13 orb-dev
  just orb-bootstrap

# Start new sessions after changing group membership and activating Zsh.
[macos]
[group('orb')]
orb-bootstrap:
  orb -m orb-dev bash -s < hosts/orb-dev/bootstrap.sh
  orb -m orb-dev bash -ec 'cd ~/code/nix-config && nix build .#homeConfigurations.orb-dev.activationPackage && ./result/activate'
  orb -m orb-dev zsh -lc 'cd ~/code/nix-config && just tools'

# Pull published changes without merging divergent histories.
[macos]
[group('orb')]
orb-sync:
  orb -m orb-dev zsh -lc 'cd ~/code/nix-config && git pull --ff-only && bash hosts/orb-dev/doctor.sh preflight && just sync'

[group('orb')]
[macos]
orb-doctor:
  orb -m orb-dev zsh -lc 'cd ~/code/nix-config && bash hosts/orb-dev/doctor.sh'

[group('system')]
skills:
  bash home/base/skills.sh install

[group('system')]
skills-up:
  bash home/base/skills.sh upgrade
