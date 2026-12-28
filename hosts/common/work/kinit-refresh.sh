set -euo pipefail
umask 077

# launchd runs one instance at a time and appends stderr to the log file.
ENV_FILE="${1:?usage: kinit-auto-refresh <env-file>}"
STATE_DIR="$HOME/Library/Application Support/kinit-auto-refresh"
BREAKER_FILE="$STATE_DIR/auth-failed.lock"
MIN_REMAINING_SECONDS=10800 # 3 hours (ticket lifetime is 10 hours)

/bin/mkdir -p "$STATE_DIR"

log() {
  printf >&2 '[%s] %s\n' "$(/bin/date '+%Y-%m-%d %H:%M:%S %z')" "$1"
}

if [[ ! -r "$ENV_FILE" ]]; then
  log "WARN env file unavailable, will retry later: $ENV_FILE"
  exit 0
fi

# shellcheck disable=SC1090
source "$ENV_FILE"
: "${PRINCIPAL:?PRINCIPAL must be set in $ENV_FILE}"
: "${TGT_SERVER:?TGT_SERVER must be set in $ENV_FILE}"

to_epoch() {
  /bin/date -j -f "%Y%m%d%H%M%S" "$1" "+%s" 2>/dev/null || echo 0
}

# Set issued_str and expires_str, both empty without a matching ticket.
read_tgt_times() {
  read -r issued_str expires_str < <(
    /usr/bin/klist --json 2>/dev/null | jq -r --arg p "$PRINCIPAL" --arg s "$TGT_SERVER" '
      select(.principal == $p) | .tickets // [] | map(select(.Principal == $s)) | first // empty
      | "\(.Issued // "") \(.Expires // "")"
    ' 2>/dev/null
  ) || true
}

now_epoch="$(/bin/date '+%s')"
read_tgt_times
issued_epoch="$(to_epoch "$issued_str")"
expires_epoch="$(to_epoch "$expires_str")"

# Circuit breaker check: avoid locking account after password rotation
if [[ -f "$BREAKER_FILE" ]]; then
  failed_epoch="$(/usr/bin/head -n 1 "$BREAKER_FILE" 2>/dev/null || echo 0)"
  [[ "$failed_epoch" =~ ^[0-9]+$ ]] || failed_epoch=0
  if (( issued_epoch > failed_epoch && expires_epoch > now_epoch )); then
    /bin/rm -f "$BREAKER_FILE"
    log "INFO circuit breaker cleared after manual refresh (issued=${issued_str}, expires=${expires_str})"
  else
    exit 0
  fi
fi

if (( expires_epoch - now_epoch > MIN_REMAINING_SECONDS )); then
  exit 0
fi

if kinit_out="$(/usr/bin/kinit --keychain "$PRINCIPAL" < /dev/null 2>&1)"; then
  read_tgt_times
  log "INFO refreshed ticket for ${PRINCIPAL} (issued=${issued_str:-unknown}, expires=${expires_str:-unknown})"
  exit 0
fi

# Network / KDC unreachable: transient, do not trip circuit breaker
if /usr/bin/grep -Eiq \
  'unable to reach any kdc|cannot contact any kdc|no route to host|host is down|network is down|network is unreachable|connection refused|timed out|temporary failure|could not resolve|name or service not known|hostname nor servname' <<< "$kinit_out"; then
  log "WARN KDC unreachable, will retry later"
  exit 0
fi

# Auth / Keychain failure: trip circuit breaker to avoid account lockout
printf '%s\n' "$now_epoch" > "$BREAKER_FILE"
log "ERROR auth failed, circuit breaker tripped (run 'kinit --keychain ${PRINCIPAL}' manually to recover)"
/usr/bin/osascript -e 'display notification "请手动执行 kinit --keychain 更新密码，成功后自动恢复" with title "Kerberos 自动续票已暂停"' >/dev/null 2>&1 || true
