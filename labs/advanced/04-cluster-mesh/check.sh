source "$ROOT/lib/assert.sh"
e="kubectl --context kind-ckne-east"
both() { local o; o=$($e exec -n global tester -- sh -c 'for i in $(seq 20); do curl -s -m 2 http://echo; done'); grep -q east <<<"$o" && grep -q west <<<"$o"; }
failover() {
  local rc; $e scale deploy echo -n global --replicas=0 >/dev/null; sleep 8
  $e exec -n global tester -- curl -s -m 3 http://echo | grep -q west; rc=$?
  $e scale deploy echo -n global --replicas=1 >/dev/null; $e rollout status deploy/echo -n global --timeout=120s >/dev/null; return $rc
}
expect_ok "east client is served by both clusters" both
expect_ok "still served when east backends are gone" failover
finish
