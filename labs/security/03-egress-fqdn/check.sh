source "$ROOT/lib/assert.sh"
legacy=$(cat "$STATE/legacy-ip")
get() { kubectl exec -n "$1" app -- curl -sf -m 3 "http://$2"; }
fqdn() { kubectl get cnp -n billing -o yaml | grep -q 'toFQDNs'; }
expect_ok   "billing policy uses toFQDNs"          fqdn
expect_ok   "billing -> api.partner.lab"           get billing api.partner.lab
expect_fail "billing -> legacy.partner.lab blocked" get billing legacy.partner.lab
expect_fail "billing -> any other external host blocked" get billing "$(cat "$STATE/other-ip")"
expect_fail "billing -> partner on another port blocked" get billing api.partner.lab:8080
expect_ok   "reports -> other host still allowed"   get reports "$(cat "$STATE/other-ip")"
expect_fail "billing -> kube API blocked"          kubectl exec -n billing app -- curl -sk -m 3 https://kubernetes.default.svc
expect_ok   "reports -> api.partner.lab"           get reports api.partner.lab
expect_fail "reports -> legacy blocked"            get reports "$legacy"
expect_ok   "a cluster-wide policy exists"         bash -c '[ -n "$(kubectl get ccnp -o name)" ]'
finish
