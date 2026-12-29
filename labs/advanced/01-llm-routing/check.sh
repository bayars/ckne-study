source "$ROOT/lib/assert.sh"
call() { kubectl exec -n llm tester -- curl -sf -m 8 http://inference-istio/v1/completions -H 'content-type: application/json' -d '{"model":"reviews-1","prompt":"hi","max_tokens":5}' | grep -q '"choices"'; }
expect_ok "InferencePool 'models' points at epp" bash -c '[ "$(kubectl get inferencepool models -n llm -o jsonpath={.spec.endpointPickerRef.name})" = epp ]'
expect_ok "route backend is the InferencePool" bash -c 'kubectl get httproute -n llm -o jsonpath="{.items[*].spec.rules[*].backendRefs[*].kind}" | grep -q InferencePool'
expect_ok "request timeout is 300s" bash -c 'kubectl get httproute -n llm -o jsonpath="{.items[*].spec.rules[*].timeouts.request}" | grep -qE "300s|5m"'
expect_ok "completion answered through the gateway" call
finish
