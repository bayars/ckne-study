source "$ROOT/lib/assert.sh"
dnslog() { local p; for p in $(kubectl get pod -n kube-system -l k8s-app=cilium -o name); do kubectl exec -n kube-system "$p" -c cilium-agent -- hubble observe -n audit --protocol dns --since 1m; done | grep -q 'exfil-drop.test'; }
ans() { [ "$(kubectl get cm answer -n audit -o jsonpath="{.data.$1}")" = "$2" ]; }
expect_ok "DNS queries are visible at L7 in Hubble" dnslog
expect_ok "checkout still reaches payments" kubectl exec -n audit checkout -- curl -sf -m 3 http://payments
expect_ok "batch still resolves cluster names" kubectl exec -n audit batch -- timeout 5 nslookup -type=a payments.audit.svc.cluster.local.
expect_ok "suspicious pod identified" ans exfil batch
expect_ok "denied pod identified" ans denied reporting
finish
