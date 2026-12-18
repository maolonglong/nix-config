set -euo pipefail
trap 'echo "OrbStack check failed: $BASH_COMMAND" >&2' ERR
[[ $(id -un) == user && $(hostname -s) == orb-dev ]]
grep -qx 'VERSION_ID="13"' /etc/os-release
systemctl is-active --quiet nix-daemon.service
nix store info >/dev/null
for file in /mnt/mac/etc/krb5.conf /mnt/mac/run/agenix/{git-work.gitconfig,ssh-work.conf,go-work.env,mise-work.toml,kinit-work.env,kinit-work.keytab}; do
  test -r "$file" || { echo "Cannot read $file" >&2; exit 1; }
done
for tool in macctl krenew kinit just; do command -v "$tool" >/dev/null; done
if [[ ${1:-} == preflight ]]; then exit 0; fi

for mode in -lc -c; do
  zsh "$mode" 'set -e; cd ~; mise --version; go version; delta --version; git var GIT_AUTHOR_IDENT >/dev/null; ssh -G github.com >/dev/null 2>&1'
done
systemctl --user is-active kinit-refresh.timer atuin-devbox.service
klist -s
curl -fsS --max-time 5 --noproxy '*' http://127.0.0.1:18888/ >/dev/null
echo 'orb-dev OK'
