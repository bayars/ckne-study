source "$ROOT/lib/assert.sh"
pool() { [ "$(kubectl get ippools.crd.projectcalico.org finance-pool -o jsonpath='{.spec.cidr} {.spec.blockSize} {.spec.vxlanMode} {.spec.natOutgoing}')" = "10.245.0.0/24 28 Always true" ]; }
ledger_ips() { local ips; ips=$(kubectl get pod -n finance -o jsonpath='{.items[*].status.podIP}'); [ "$(wc -w <<<"$ips")" -eq 3 ] && ! tr ' ' '\n' <<<"$ips" | grep -qv '^10\.245\.0\.'; }
default_ip() {
  kubectl delete pod probe -n legacy --ignore-not-found --grace-period=1 >/dev/null 2>&1
  kubectl run probe -n legacy --image=nginx:1.29-alpine --restart=Never >/dev/null 2>&1
  kubectl wait --for=condition=Ready pod/probe -n legacy --timeout=90s >/dev/null && kubectl get pod probe -n legacy -o jsonpath='{.status.podIP}' | grep -q '^10\.244\.'
}
expect_ok "finance-pool is 10.245.0.0/24, /28 blocks, VXLAN, NAT outgoing" pool
expect_ok "namespace is pinned to the pool" bash -c 'kubectl get ns finance -o jsonpath="{.metadata.annotations.cni\.projectcalico\.org/ipv4pools}" | grep -q finance-pool'
expect_ok "3 ledger pods addressed from finance-pool" ledger_ips
expect_ok "other namespaces use the default pool" default_ip
expect_ok "block holds 16 addresses" bash -c '[ "$(kubectl get cm answer -n finance -o jsonpath={.data.block-size})" = 16 ]'
finish
