source "$ROOT/lib/assert.sh"
get() { kubectl exec -n "$1" "$2" -- curl -sf -m 3 http://ledger.bank; }
# namespace-wide or mesh-wide, not limited to one workload
strict() { kubectl get peerauthentication -A -o jsonpath='{range .items[*]}{.metadata.namespace} {.spec.mtls.mode} [{.spec.selector}]{"\n"}{end}' | grep -qE '^(bank|istio-system) STRICT \[\]$'; }
expect_ok   "namespace bank is in ambient mode" bash -c '[ "$(kubectl get ns bank -o jsonpath="{.metadata.labels.istio\.io/dataplane-mode}")" = ambient ]'
expect_ok   "PeerAuthentication is STRICT" strict
expect_ok   "teller -> ledger" get bank teller
expect_fail "stranger -> ledger refused" get outside stranger
finish
