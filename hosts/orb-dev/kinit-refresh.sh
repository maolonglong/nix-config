set -euo pipefail
export LC_ALL=C

# krenew leaves tickets with at least three hours remaining untouched.
if /usr/bin/krenew -H 180 >/dev/null 2>&1; then
  exit 0
fi

keytab=/mnt/mac/run/agenix/kinit-work.keytab
env_file=/mnt/mac/run/agenix/kinit-work.env
if [[ ! -r "$keytab" || ! -r "$env_file" || ! -r "$KRB5_CONFIG" ]]; then
  echo "Work Mac configuration unavailable. Will retry later." >&2
  exit 0
fi

# Only retry a rejected key after its file has been replaced.
stamp=$(/usr/bin/stat -Lc '%d:%i:%y' "$keytab")
blocked="$STATE_DIRECTORY/rejected-key"
if [[ -f "$blocked" && $(<"$blocked") == "$stamp" ]]; then
  echo "Keytab login paused until the work keytab is replaced." >&2
  exit 1
fi

# shellcheck disable=SC1090
source "$env_file"
if error=$(/usr/bin/kinit -r 7d -k -t "$keytab" "${PRINCIPAL:?missing work principal}" 2>&1); then
  /usr/bin/rm -f "$blocked"
  exit 0
fi

case "$error" in
  *"Cannot contact any KDC"*|*"Cannot find KDC"*|*"Network is unreachable"*|*"Connection timed out"*|*"Temporary failure"*)
    echo "KDC unreachable. Will retry later." >&2
    ;;
  *)
    printf '%s\n' "$stamp" > "$blocked"
    echo "Keytab authentication failed. Pausing keytab login until replacement." >&2
    exit 1
    ;;
esac
