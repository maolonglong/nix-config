set -euo pipefail
export STATE_DIRECTORY="$PWD" WORK_SECRETS="$PWD"
export KRB5_CONFIG="$PWD/krb5.conf"
touch kinit-work.keytab "$KRB5_CONFIG"
echo PRINCIPAL=test > kinit-work.env
printf -v KEYTAB_VERSION "%064d" 1; export KEYTAB_VERSION
krenew() { return "${RENEW:-1}"; }
kinit() {
  echo login >> calls
  if [[ -n "${FAIL:-}" ]]; then echo "$FAIL" >&2; return 1; fi
}
export -f krenew kinit
RENEW=0 bash "$1"
test ! -e calls
FAIL='Cannot contact any KDC' bash "$1"
test ! -e rejected-key
if FAIL='Preauthentication failed' bash "$1"; then exit 1; fi
mv kinit-work.keytab old
touch kinit-work.keytab
if bash "$1"; then exit 1; fi
test "$(wc -l < calls)" -eq 2
printf -v KEYTAB_VERSION "%064d" 2; export KEYTAB_VERSION
bash "$1"
test ! -e rejected-key
for i in 1 2 3 4; do
  if FAIL=unknown bash "$1"; then exit 1; fi
done
test "$(wc -l < calls)" -eq 6
# A usable ticket, such as one from a manual kinit-work, lifts the pause.
RENEW=0 bash "$1"
test ! -e rejected-key
bash "$1"
test "$(wc -l < calls)" -eq 7
