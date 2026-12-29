source "$ROOT/lib/assert.sh"
mode() { kubectl get cm kube-proxy -n kube-system -o yaml | grep -qE '^ *mode: "?nftables"? *$'; }
rules() { docker exec ckne-worker nft list table ip kube-proxy 2>/dev/null | grep -q 'kp/echo'; }
expect_ok "kube-proxy configured for nftables" mode
expect_ok "nftables rules for kp/echo on the worker" rules
expect_ok "echo scaled to 5 and ready" bash -c '[ "$(kubectl get deploy echo -n kp -o jsonpath={.status.readyReplicas})" = 5 ]'
expect_ok "answer records the original backend count" bash -c '[ "$(kubectl get cm answer -n kp -o jsonpath={.data.backends})" = 3 ]'
expect_ok "service still answers" kubectl exec -n kp tester -- curl -sf -m 3 http://echo
finish
