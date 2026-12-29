# Assertions for check.sh. Each retries, because policies and routes take time.
_P=0; _T=0; RETRY=${RETRY:-4}; DELAY=${DELAY:-3}
_report() { _T=$((_T+1)); if [ "$1" = 0 ]; then _P=$((_P+1)); echo "  PASS  $2"; else echo "  FAIL  $2"; _TBAD=1; fi; }
# Mock exams: task <points> "<title>" groups the assertions that follow; all must pass to score.
_W=0; _WT=0; _TW=0; _TBAD=0
_close() { if [ "$_TW" -gt 0 ]; then _WT=$((_WT+_TW)); [ "$_TBAD" = 0 ] && _W=$((_W+_TW)); fi; }
task() { _close; _TW=$1; _TBAD=0; echo; echo "[$1 pts] $2"; }
# expect_ok "<desc>" cmd...   passes when cmd succeeds
expect_ok() { local d=$1 i; shift; for ((i=0;i<RETRY;i++)); do "$@" >/dev/null 2>&1 && { _report 0 "$d"; return; }; [ $((i+1)) -lt "$RETRY" ] && sleep "$DELAY"; done; _report 1 "$d"; }
# expect_fail "<desc>" cmd... passes when cmd fails. Always pair with an expect_ok from the same client.
expect_fail() { local d=$1 i; shift; for ((i=0;i<RETRY;i++)); do "$@" >/dev/null 2>&1 || { _report 0 "$d"; return; }; [ $((i+1)) -lt "$RETRY" ] && sleep "$DELAY"; done; _report 1 "$d"; }
# http_code <ns> <pod> <url> [curl args...]
http_code() { local ns=$1 p=$2 u=$3; shift 3; kubectl exec -n "$ns" "$p" -- curl -s -o /dev/null -w '%{http_code}' -m 3 "$@" "$u" 2>/dev/null; }
# is_code <code> <ns> <pod> <url> [curl args...]
is_code() { local want=$1; shift; [ "$(http_code "$@")" = "$want" ]; }
wait_ready() { kubectl wait --for=condition=Ready pod --all -n "$1" --timeout=600s >/dev/null; }
finish() {
  _close
  if [ "$_WT" -gt 0 ]; then echo; echo "score: $_W/$_WT (pass mark 67%)"; [ $((_W*100)) -ge $((_WT*67)) ]; exit $?; fi
  echo; echo "score: $_P/$_T"; [ "$_T" -gt 0 ] && [ "$_P" -eq "$_T" ]; exit $?
}
