source "$ROOT/lib/assert.sh"
prom() { kubectl exec -n monitoring deploy/prometheus -- wget -qO- "http://localhost:9090/api/v1/query?query=$1"; }
drops() { prom 'hubble_drop_total' | grep -q 'crawler-7'; }
expect_ok "Prometheus has hubble_drop_total labelled by pod" drops
# DNS series appear only when a DNS L7 rule is in place, so for DNS check the setting, not the data.
all_types() { local c m; c=$(kubectl get cm cilium-config -n kube-system -o jsonpath='{.data.hubble-metrics}'); for m in dns tcp flow drop; do grep -qw "$m" <<<"${c//:/ }" || return 1; done; for m in hubble_tcp_flags_total hubble_flows_processed_total; do prom "$m" | grep -q '"__name__"' || return 1; done; }
expect_ok "DNS, TCP and flow metrics enabled too" all_types
expect_ok "existing Cilium settings kept" bash -c '[ "$(kubectl get cm cilium-config -n kube-system -o jsonpath={.data.enable-egress-gateway})" = true ]'
expect_ok "culprit identified" bash -c '[ "$(kubectl get cm answer -n monitoring -o jsonpath={.data.culprit})" = crawler-7 ]'
finish
