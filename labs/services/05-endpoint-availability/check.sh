source "$ROOT/lib/assert.sh"
kubectl rollout status deploy/shop -n ha --timeout=120s >/dev/null
no_loss() {
  local f=/tmp/probe$$-$RANDOM ip; ip=$(kubectl get svc shop -n ha -o jsonpath="{.spec.clusterIP}")  # by IP: this measures endpoints, not DNS
  kubectl exec -n ha tester -- sh -c "(while [ ! -f $f.stop ]; do curl -sf -o /dev/null -m 2 -w \"%{time_namelookup}/%{time_connect}/%{time_total} %{errormsg}\" http://$ip >$f.last || echo \"\$(date +%T) dns/connect/total \$(cat $f.last)\" >>$f.err; sleep 0.2; done) >/dev/null 2>&1 &"
  sleep 2
  kubectl rollout restart deploy/shop -n ha >/dev/null; sleep 3
  kubectl rollout status deploy/shop -n ha --timeout=150s >/dev/null; sleep 12
  kubectl exec -n ha tester -- sh -c "touch $f.stop; sleep 3; [ ! -s $f.err ] || { echo \"lost requests: \$(wc -l <$f.err)\"; head -3 $f.err; exit 1; }" >"$STATE/probe.txt"
}
RETRY=1
expect_ok "rollout restart drops no requests" no_loss
[ -s "$STATE/probe.txt" ] && sed "s/^/        /" "$STATE/probe.txt"
pdb_ok() { kubectl get pdb -n "$1" -o jsonpath='{range .items[*]}{.status.expectedPods} {.status.desiredHealthy}{"\n"}{end}' | grep -qx "3 $2"; }
expect_ok "PodDisruptionBudget keeps 2 available" pdb_ok ha 2
expect_ok "Service prefers same zone" bash -c 'kubectl get svc shop -n ha -o jsonpath={.spec.trafficDistribution} | grep -qE "PreferSameZone|PreferClose"'
finish
