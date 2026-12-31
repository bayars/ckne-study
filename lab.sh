#!/usr/bin/env bash
# CKNE lab runner: ./lab.sh list|up|check|solve|explain|reset|task|down [lab]
set -uo pipefail
export ROOT; ROOT=$(cd "$(dirname "$0")" && pwd)
export KUBECONFIG="$ROOT/.kubeconfig"
export PATH="$ROOT/bin:$PATH"
export STATE=${CKNE_STATE:-$ROOT/.state}
set -a; source "$ROOT/versions.env"; set +a; source "$ROOT/lib/cluster.sh"; source "$ROOT/lib/cache.sh"

usage() { sed -n '2s/^# //p' "$0"; exit 2; }
all_labs() { (cd "$ROOT" && find labs mocks -name lab.env 2>/dev/null | sed 's|/lab.env$||; s|^labs/||' | sort); }
resolve() {
  local m; m=$(all_labs | grep -F -x -- "$1") || m=$(all_labs | grep -F -- "$1")
  if [ -z "$m" ]; then echo "no such lab: $1 (see ./lab.sh list)" >&2; exit 2; fi
  if [ "$(wc -l <<<"$m")" -ne 1 ]; then echo "ambiguous: $1 matches:" >&2; echo "$m" >&2; exit 2; fi
  echo "$m"
}
lab_dir() { if [ -d "$ROOT/labs/$1" ]; then echo "$ROOT/labs/$1"; else echo "$ROOT/$1"; fi; }
# Undo the previously active lab: its cleanup.sh, then every lab namespace.
reset_active() {
  [ -f "$STATE/active" ] && cluster_exists || return 0
  local a d; a=$(cat "$STATE/active"); d=$(lab_dir "$a")
  if [ -f "$d/cleanup.sh" ]; then bash "$d/cleanup.sh" || echo "warning: cleanup failed; './lab.sh down' gives a clean slate" >&2; fi
  # a mock changes too much to undo piece by piece
  if [[ $a == mocks/* ]]; then delete_cluster; return 0; fi
  kubectl delete ns -l ckne-lab=true --ignore-not-found --timeout=120s
  rm -f "$STATE/active"
}

cmd=${1:-}; [ -n "$cmd" ] || usage
case $cmd in
  list) all_labs ;;
  down) delete_cluster; cache_stop ;;
  up|check|solve|reset|task|explain)
    [ -n "${2:-}" ] || usage
    lab=$(resolve "$2") || exit 2; dir=$(lab_dir "$lab")
    source "$dir/lab.env"
    case $cmd in
      up)
        if { [ -n "${FRESH:-}" ] || [[ $(cat "$STATE/active" 2>/dev/null) == mocks/* ]]; } && cluster_exists; then
          [ "$(($(avail_mb) + 2500))" -ge "$NEED_MB" ] && delete_cluster
        fi
        ensure_cluster "$PROFILE" "$NEED_MB" || exit $?
        reset_active
        mkdir -p "$STATE"; echo "$lab" > "$STATE/active"
        (cd "$dir" && bash -e setup.sh) || { echo "setup failed" >&2; exit 1; }
        echo; cat "$dir/task.md"; echo; echo "Time target: $MINUTES min. Check with: ./lab.sh check $lab" ;;
      reset)
        a=$(cat "$STATE/active" 2>/dev/null)
        [ -z "$a" ] || [ "$a" = "$lab" ] || { echo "active lab is $a, not $lab" >&2; exit 1; }
        reset_active ;;
      task) cat "$dir/task.md" ;;
      check|solve)
        [ "$(cat "$STATE/active" 2>/dev/null)" = "$lab" ] || { echo "run './lab.sh up $lab' first" >&2; exit 1; }
        cd "$dir" || exit 1
        [ $cmd = check ] && exec bash check.sh
        rc=0; bash solution.sh || rc=$?
        echo; cat explain.md
        [ $rc -eq 0 ] || echo "solve stopped with errors (exit $rc); see the messages above" >&2
        exit $rc ;;
      explain) cat "$dir/explain.md" ;;
    esac ;;
  *) usage ;;
esac
