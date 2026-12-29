source "$ROOT/lib/assert.sh"
RETRY=3
ex() { local n=$1 p=$2; shift 2; kubectl exec -n "$n" "$p" -- "$@"; }
jp() { kubectl get "$1" "$2" -n "$3" -o jsonpath="{$4}"; }
eq() { local w=$1; shift; [ "$("$@")" = "$w" ]; }

task 8 "Multus"
net1() { ex m1 agent ip -4 -o addr show net1 | grep -q 'inet 172\.31\.0\.'; }
expect_ok "agent has net1 on the storage network" net1
task 7 "node routing"
expect_ok "client -> server" ex m2 client curl -sf -m 3 "http://$(cat "$STATE/server-ip")"
task 6 "kube-proxy mode"
expect_ok "nftables rules on the worker" bash -c 'docker exec ckne-worker nft list table ip kube-proxy | grep -q m3/echo'
task 6 "CoreDNS"
dnsq() { ex m4 caller timeout 4 nslookup -type=a api.shop.example. | grep -q "Address: $(jp svc api m4 .spec.clusterIP)$"; }
expect_ok "api.shop.example -> Service" dnsq
logged() { ex m4 caller timeout 4 nslookup -type=a marker-ckne.m4.svc.cluster.local. >/dev/null 2>&1; sleep 2; kubectl logs -n kube-system -l k8s-app=kube-dns --since=60s --tail=-1 | grep -q marker-ckne; }
expect_ok "queries are logged" logged
task 6 "Service troubleshooting"
expect_ok "caller -> red" ex m5 caller curl -sf -m 3 http://red
expect_ok "caller -> blue" ex m5 caller curl -sf -m 3 http://blue
task 7 "availability"
expect_ok "PreferSameZone" bash -c 'kubectl get svc shop -n m6 -o jsonpath={.spec.trafficDistribution} | grep -qE "PreferSameZone|PreferClose"'
pdb_ok() { kubectl get pdb -n "$1" -o jsonpath='{range .items[*]}{.status.expectedPods} {.status.desiredHealthy}{"\n"}{end}' | grep -qx "3 $2"; }
expect_ok "PDB keeps 2 available" pdb_ok m6 2
expect_ok "maxUnavailable 0" eq 0 jp deploy shop m6 .spec.strategy.rollingUpdate.maxUnavailable
task 20 "LLM routing"
llmcall() { ex llm tester curl -sf -m 8 http://ai-istio/v1/completions -H 'content-type: application/json' -d '{"model":"reviews-1","prompt":"hi","max_tokens":5}' | grep -q '"choices"'; }
expect_ok "InferencePool 'pool' uses epp" eq epp jp inferencepool pool llm .spec.endpointPickerRef.name
expect_ok "completion through the gateway" llmcall
task 8 "mTLS"
expect_ok "teller -> ledger" ex m8 teller curl -sf -m 3 http://ledger
expect_fail "stranger refused" ex m8-out stranger curl -sf -m 3 http://ledger.m8
task 10 "authorization"
expect_ok "buyer GET 200" is_code 200 m9 buyer http://api
expect_ok "buyer POST 403" is_code 403 m9 buyer http://api -X POST
expect_ok "intern GET 403" is_code 403 m9 intern http://api
task 7 "NetworkPolicy"
expect_ok "app -> db" ex m10 app curl -sf -m 3 http://db
expect_fail "other -> db denied" ex m10 other curl -sf -m 3 http://db
task 9 "tracing"
RETRY=12; DELAY=5
expect_ok "Telemetry uses jaeger" bash -c 'kubectl get telemetry -A -o yaml | grep -q "name: jaeger"'
expect_ok "spans received from waypoint" bash -c 'kubectl exec -n trace load -- curl -sf -m 5 http://jaeger.observability:16686/api/v3/services | grep -q inventory.trace'
expect_ok "slow service" eq inventory jp cm answer trace .data.slow
RETRY=2
task 6 "access logs"
expect_ok "caller identified" eq indexer jp cm answer m12 .data.caller
finish
