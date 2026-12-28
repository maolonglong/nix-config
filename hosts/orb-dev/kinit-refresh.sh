set -euo pipefail
export LC_ALL=C
umask 077

blocked="$STATE_DIRECTORY/rejected-key"

# Keep usable tickets and renew only within three hours of expiry. A usable
# ticket after a rejection means someone logged in manually, so lift the pause.
if krenew -H 180 >/dev/null 2>&1; then
  rm -f "$blocked"
  exit 0
fi

keytab="$WORK_SECRETS/kinit-work.keytab"
env_file="$WORK_SECRETS/kinit-work.env"
for file in "$keytab" "$env_file" "$KRB5_CONFIG"; do
  if [[ ! -r "$file" ]]; then
    echo "Work Mac configuration unavailable. Will retry later." >&2
    exit 0
  fi
done

# agenix can replace the inode even when the encrypted file is unchanged.
stamp=$KEYTAB_VERSION
[[ "$stamp" =~ ^[a-f0-9]{64}$ ]] || exit 1
failures=0
if [[ -s "$blocked" ]]; then
  read -r previous attempts < "$blocked"
  if [[ "$previous" == "$stamp" ]]; then
    failures=$attempts
    if (( failures >= 3 )); then
      echo "Keytab login paused until the work keytab is replaced." >&2
      exit 1
    fi
  fi
fi

# shellcheck disable=SC1090
source "$env_file"
if error=$(kinit -r 7d -k -t "$keytab" "${PRINCIPAL:?missing work principal}" 2>&1); then
  rm -f "$blocked"
  exit 0
fi

case "$error" in
  *"Cannot contact any KDC"*|*"Cannot find KDC"*|*"Network is unreachable"*|*"Connection timed out"*|*"Temporary failure"*)
    echo "KDC unreachable. Will retry later." >&2
    exit 0
    ;;
  *"Preauthentication failed"*|*"Password incorrect"*|*"credentials have been revoked"*|*"Keytab contains no suitable keys"*|*"Client not found"*|*"Password has expired"*)
    failures=3
    ;;
  *)
    failures=$((failures + 1))
    ;;
esac
printf '%s %d\n' "$stamp" "$failures" > "$blocked"
echo "Keytab login failed. Remaining automatic retries: $((3 - failures))." >&2
exit 1
