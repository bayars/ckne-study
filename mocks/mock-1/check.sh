source "$ROOT/lib/assert.sh"
RETRY=2
ex() { local n=$1 p=$2; shift 2; kubectl exec -n "$n" "$p" -- "$@"; }
jp() { kubectl get "$1" "$2" -n "$3" -o jsonpath="{$4}"; }
eq() { local w=$1; shift; [ "$("$@")" = "$w" ]; }
gwip() { jp gateway "$2" "$1" '.status.addresses[0].value'; }
nodeip() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' | awk '{print $1}'; }

task 8 "packet drop"
expect_ok "caller -> stock" ex t1 caller curl -sf -m 3 "http://$(jp pod stock t1 .status.podIP)"
task 7 "pod DNS"
expect_ok "clerk -> billing by name" ex t2 clerk curl -sf -m 3 http://billing
task 5 "broken Service"
expect_ok "pricing answers" ex t3 caller curl -sf -m 3 http://pricing
task 5 "NodePort"
np() { eq "NodePort 30080 Local" jp svc portal-ext t4 '.spec.type} {.spec.ports[0].nodePort} {.spec.externalTrafficPolicy' && docker exec ckne-worker curl -sf -m 3 "http://$(nodeip ckne-worker):30080" | grep -q '^portal'; }
expect_ok "node port 30080 serves portal, source IP kept" np
task 5 "CoreDNS"
dnsq() { ex t3 caller timeout 4 nslookup -type=a "$1" | grep -q "Address: $2"; }
expect_ok "metrics.corp.internal -> 10.55.0.5" dnsq metrics.corp.internal. 10.55.0.5
expect_ok "existing record still resolves" dnsq api.partner.lab. "$(cat "$STATE/partner-ip")"
task 7 "Gateway routing"
r() { ex t6 caller curl -s -m 3 -D - "http://$(gwip t6 gw)/" "$@"; }
expect_ok "default -> stable with header" bash -c "$(declare -f r ex jp gwip); o=\$(r); grep -q '^stable' <<<\"\$o\" && grep -qi '^x-served-by: gw' <<<\"\$o\""
expect_ok "x-env: beta -> beta" bash -c "$(declare -f r ex jp gwip); r -H 'x-env: beta' | grep -q '^beta'"
task 3 "endpoints and PDB"
expect_ok "cart answers" ex t7 caller curl -sf -m 3 http://cart
pdb_ok() { kubectl get pdb -n "$1" -o jsonpath='{range .items[*]}{.status.expectedPods} {.status.desiredHealthy}{"\n"}{end}' | grep -qx "3 $2"; }
expect_ok "PDB allows one disruption" pdb_ok t7 2
task 8 "egress gateway"
seen() { ex "$1" ledger curl -s -m 3 "http://$(cat "$STATE/audit-ip")" | grep -qw "from $(nodeip "$2")"; }
expect_ok "t8 leaves via worker" seen t8 ckne-worker
expect_ok "t8-other unaffected" seen t8-other ckne-control-plane
task 12 "BGP"
lbip() { jp svc site-lb t9 '.status.loadBalancer.ingress[0].ip'; }
routes() { docker exec ckne-ext-router vtysh -c 'show ip route bgp'; }
expect_ok "router learned the LB IP" bash -c "ip=\$(kubectl get svc site-lb -n t9 -o jsonpath='{.status.loadBalancer.ingress[0].ip}'); [ -n \"\$ip\" ] && docker exec ckne-ext-router vtysh -c 'show ip route bgp' | grep -qF \"\$ip/32\""
expect_ok "pod CIDRs not advertised" bash -c '! docker exec ckne-ext-router vtysh -c "show ip route bgp" | grep -q "/24"'
task 7 "NetworkPolicy"
api="http://api.t10-api"
expect_ok   "front in team=web allowed" ex t10-web front curl -sf -m 3 $api
expect_fail "other pod in team=web denied" ex t10-web debug curl -sf -m 3 $api
expect_fail "front elsewhere denied" ex t10-x front curl -sf -m 3 $api
task 6 "L7 policy"
expect_ok "GET /manual 200" is_code 200 t11 reader http://docs/manual
expect_ok "GET /other 403"  is_code 403 t11 reader http://docs/other
task 6 "FQDN egress"
expect_ok   "partner allowed" ex t12 worker curl -sf -m 3 http://api.partner.lab
expect_fail "other egress blocked" ex t12 worker curl -sf -m 3 "http://$(cat "$STATE/audit-ip")"
task 6 "Gateway TLS"
tls() {
  local ip; ip=$(gwip t13 tls-gw); [ -n "$ip" ] || return 1
  jp certificate secure-tls t13 .spec >/dev/null 2>&1
  ex t13 caller curl -sfk -m 4 --resolve "secure.lab.test:443:$ip" https://secure.lab.test/ | grep -q '^secure'
}
expect_ok "HTTPS answers through tls-gw" tls
cert_ok() { kubectl get certificate -n t13 -o jsonpath='{range .items[*]}{.spec.secretName} {.status.conditions[?(@.type=="Ready")].status} {.spec.dnsNames}{"\n"}{end}' | grep -q '^secure-tls True .*secure\.lab\.test'; }
expect_ok "certificate is Ready for the host" cert_ok
task 8 "audit flows"
expect_ok "denied pod recorded" eq bravo jp cm answer t14 .data.denied
task 7 "Hubble metrics"
metrics() { local p; p=$(kubectl get pod -n kube-system -l k8s-app=cilium --field-selector spec.nodeName=ckne-worker -o name); kubectl get cm cilium-config -n kube-system -o jsonpath='{.data.hubble-metrics}' | grep -q drop && kubectl get cm cilium-config -n kube-system -o jsonpath='{.data.hubble-metrics}' | grep -q flow; }
expect_ok "drop and flow metrics enabled" metrics
expect_ok "agents are serving them" docker exec ckne-worker curl -sf -m 3 -o /dev/null http://127.0.0.1:9965/metrics
expect_ok "existing settings kept" eq true jp cm cilium-config kube-system .data.enable-egress-gateway
finish
