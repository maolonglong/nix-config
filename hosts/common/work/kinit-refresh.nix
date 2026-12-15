{
  config,
  osConfig,
  pkgs,
  ...
}: let
  kinitRefresh = pkgs.writeShellScript "kinit-auto-refresh" ''
    set -euo pipefail

    ENV_FILE="''${1:?usage: kinit-auto-refresh <env-file> [--force]}"
    FORCE=0
    if [[ "''${2:-}" == "--force" ]]; then
      FORCE=1
    fi

    LOG_FILE="$HOME/Library/Logs/kinit-refresh.log"
    STATE_DIR="$HOME/Library/Application Support/kinit-auto-refresh"
    BREAKER_FILE="$STATE_DIR/auth-failed.lock"
    LOCK_DIR="$STATE_DIR/run.lock"
    MAX_LOG_BYTES=1048576
    MIN_REMAINING_SECONDS=10800 # 3 hours (ticket lifetime is 10 hours)

    /bin/mkdir -p "$STATE_DIR" "$(/usr/bin/dirname "$LOG_FILE")"

    log() {
      local ts
      ts="$(/bin/date '+%Y-%m-%d %H:%M:%S %z')"
      printf '[%s] %s\n' "$ts" "$1" >> "$LOG_FILE"
    }

    if [[ ! -r "$ENV_FILE" ]]; then
      log "WARN env file unavailable, will retry later: $ENV_FILE"
      exit 0
    fi

    # shellcheck disable=SC1090
    source "$ENV_FILE"
    : "''${PRINCIPAL:?PRINCIPAL must be set in $ENV_FILE}"
    : "''${TGT_SERVER:?TGT_SERVER must be set in $ENV_FILE}"

    rotate_log_if_needed() {
      if [[ -f "$LOG_FILE" ]]; then
        local size
        size="$(/usr/bin/stat -f%z "$LOG_FILE" 2>/dev/null || echo 0)"
        if (( size > MAX_LOG_BYTES )); then
          local tmp_log="''${LOG_FILE}.tmp"
          /usr/bin/tail -n 500 "$LOG_FILE" > "$tmp_log" && /bin/mv "$tmp_log" "$LOG_FILE"
        fi
      fi
    }

    acquire_lock() {
      if /bin/mkdir "$LOCK_DIR" 2>/dev/null; then
        trap '/bin/rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT
        return 0
      fi
      # Clear stale lock older than 5 minutes
      local mtime now
      mtime="$(/usr/bin/stat -f%m "$LOCK_DIR" 2>/dev/null || echo 0)"
      now="$(/bin/date '+%s')"
      if (( now - mtime > 300 )); then
        /bin/rmdir "$LOCK_DIR" 2>/dev/null || true
        if /bin/mkdir "$LOCK_DIR" 2>/dev/null; then
          trap '/bin/rmdir "$LOCK_DIR" 2>/dev/null || true' EXIT
          return 0
        fi
      fi
      exit 0
    }

    to_epoch() {
      local ts="$1"
      if [[ -z "$ts" ]]; then
        echo 0
        return
      fi
      /bin/date -j -f "%Y%m%d%H%M%S" "$ts" "+%s" 2>/dev/null || echo 0
    }

    read_tgt_times() {
      local json
      json="$(/usr/bin/klist --json 2>/dev/null || true)"
      if [[ -z "$json" ]]; then
        echo ""
        return
      fi
      printf '%s' "$json" | ${pkgs.jq}/bin/jq -r --arg p "$PRINCIPAL" --arg s "$TGT_SERVER" '
        if .principal == $p then
          (.tickets // [] | map(select(.Principal == $s)) | first |
            if . then "\(.Issued // "") \(.Expires // "")" else "" end)
        else
          ""
        end
      ' 2>/dev/null || echo ""
    }

    rotate_log_if_needed
    acquire_lock

    now_epoch="$(/bin/date '+%s')"
    tgt_pair="$(read_tgt_times)"
    issued_str=""
    expires_str=""
    if [[ -n "$tgt_pair" ]]; then
      read -r issued_str expires_str <<< "$tgt_pair"
    fi
    issued_epoch="$(to_epoch "$issued_str")"
    expires_epoch="$(to_epoch "$expires_str")"

    # Circuit breaker check: avoid locking account after password rotation
    if [[ -f "$BREAKER_FILE" ]]; then
      failed_epoch="$(/usr/bin/head -n 1 "$BREAKER_FILE" 2>/dev/null || echo 0)"
      [[ "$failed_epoch" =~ ^[0-9]+$ ]] || failed_epoch=0
      if (( issued_epoch > failed_epoch && expires_epoch > now_epoch )); then
        /bin/rm -f "$BREAKER_FILE"
        log "INFO circuit breaker cleared after manual refresh (issued=''${issued_str}, expires=''${expires_str})"
      elif (( FORCE == 0 )); then
        exit 0
      fi
    fi

    # Skip refresh if current TGT still has plenty of lifetime left
    if (( FORCE == 0 && expires_epoch > now_epoch )); then
      remaining=$(( expires_epoch - now_epoch ))
      if (( remaining > MIN_REMAINING_SECONDS )); then
        exit 0
      fi
    fi

    set +e
    kinit_out="$(/usr/bin/kinit --keychain "$PRINCIPAL" < /dev/null 2>&1)"
    rc=$?
    set -e

    if (( rc == 0 )); then
      /bin/rm -f "$BREAKER_FILE"
      new_pair="$(read_tgt_times)"
      new_issued=""
      new_expires=""
      if [[ -n "$new_pair" ]]; then
        read -r new_issued new_expires <<< "$new_pair"
      fi
      log "INFO refreshed ticket for ''${PRINCIPAL} (issued=''${new_issued:-unknown}, expires=''${new_expires:-unknown})"
      exit 0
    fi

    err_summary="$(printf '%s' "$kinit_out" | /usr/bin/tr '\r\n' ' ' | /usr/bin/sed 's/  */ /g; s/^ //; s/ $//')"
    [[ -n "$err_summary" ]] || err_summary="exit code ''${rc}"

    # Network / KDC unreachable: transient, do not trip circuit breaker
    if printf '%s' "$err_summary" | /usr/bin/grep -Eiq \
      'unable to reach any kdc|cannot contact any kdc|no route to host|host is down|network is down|network is unreachable|connection refused|timed out|temporary failure|could not resolve|name or service not known|hostname nor servname'; then
      log "WARN KDC unreachable, will retry later: ''${err_summary}"
      exit 0
    fi

    # Auth / Keychain failure: trip circuit breaker to avoid account lockout
    printf '%s\n%s\n' "$now_epoch" "$err_summary" > "$BREAKER_FILE"
    log "ERROR auth failed, circuit breaker tripped (run 'kinit --keychain ''${PRINCIPAL}' manually to recover): ''${err_summary}"
    /usr/bin/osascript -e 'display notification "请手动执行 kinit --keychain 更新密码，成功后自动恢复" with title "Kerberos 自动续票已暂停"' >/dev/null 2>&1 || true
    exit 0
  '';
in {
  launchd.agents.kinit-refresh = {
    enable = true;
    config = {
      Label = "org.nix-community.home.kinit-refresh";
      ProgramArguments = [
        "${kinitRefresh}"
        osConfig.age.secrets."kinit-work.env".path
      ];
      LimitLoadToSessionType = "Aqua";
      RunAtLoad = true;
      StartInterval = 1800;
      WatchPaths = ["/private/var/run/resolv.conf"];
      ThrottleInterval = 60;
      StandardErrorPath = "${config.home.homeDirectory}/Library/Logs/kinit-refresh.log";
    };
  };
}
