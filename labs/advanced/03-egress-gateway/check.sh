source "$ROOT/lib/assert.sh"
bank=$(cat "$STATE/bank-ip")
ipof() { kubectl get node "$1" -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' | awk '{print $1}'; }
seen() { kubectl exec -n "$1" app -- curl -s -m 3 "http://$bank" | grep -qw "from $(ipof "$2")"; }
expect_ok "payments leaves through the worker"       seen payments ckne-worker
expect_ok "analytics still leaves from its own node" seen analytics ckne-control-plane
finish
