source "$ROOT/lib/assert.sh"
RETRY=12; DELAY=5
spans() { kubectl exec -n trace load -- curl -sf -m 5 "http://jaeger.observability:16686/api/v3/services" | grep -q 'inventory.trace'; }
expect_ok "a Telemetry resource enables the jaeger provider" bash -c 'kubectl get telemetry -A -o yaml | grep -q "name: jaeger"'
expect_ok "sampling is 100%" bash -c 'kubectl get telemetry -A -o jsonpath="{.items[*].spec.tracing[*].randomSamplingPercentage}" | grep -qw 100'
expect_ok "Jaeger received spans from the waypoint" spans
expect_ok "slow service identified" bash -c '[ "$(kubectl get cm answer -n trace -o jsonpath={.data.slow})" = inventory ]'
finish
