source "$ROOT/lib/assert.sh"
q() { kubectl exec -n dnslab tester -- timeout 4 nslookup -type=a "$1" 2>/dev/null; }
is() { q "$1" | grep -q "Address: $2$"; }
svc=$(kubectl get svc api -n dnslab -o jsonpath='{.spec.clusterIP}')
logged() { q marker-ckne.dnslab.svc.cluster.local. >/dev/null; kubectl logs -n kube-system -l k8s-app=kube-dns --since=90s --tail=-1 | grep -q marker-ckne; }
expect_ok "db.corp.test -> 10.99.0.10"       is db.corp.test. 10.99.0.10
expect_ok "api.legacy.local -> Service IP"   is api.legacy.local. "$svc"
named() { q api.legacy.local. | grep -qE '^Name:[[:space:]]+api\.legacy\.local'; }
rewritten() { kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' | grep -qE '^ *(rewrite|template)'; }
expect_ok "answer carries the requested name" named
expect_ok "tracks the Service (no hard-coded ClusterIP)" rewritten
expect_ok "queries are logged"               logged
expect_ok "cluster DNS still works"          is api.dnslab.svc.cluster.local. "$svc"
finish
