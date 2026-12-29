source "$ROOT/lib/assert.sh"
ip() { kubectl get pod -n apps -l app=orders --field-selector status.phase=Running -o jsonpath='{.items[0].status.podIP}'; }
ex() { kubectl exec -n apps shopper -- "$@"; }
expect_ok "cluster DNS has endpoints" bash -c '[ -n "$(kubectl get endpointslice -n kube-system -l kubernetes.io/service-name=kube-dns -o jsonpath={.items[*].endpoints[*].addresses[0]})" ]'
expect_ok "pod-to-pod by IP" ex curl -sf -m 3 "http://$(ip)"
expect_ok "shopper -> http://orders by name" ex curl -sf -m 4 http://orders
finish
