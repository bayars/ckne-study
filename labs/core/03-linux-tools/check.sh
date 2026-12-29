source "$ROOT/lib/assert.sh"
ip=$(cat "$STATE/server-ip")
expect_ok "client -> server pod IP" kubectl exec -n wire client -- curl -sf -m 3 "http://$ip"
expect_ok "no blackhole route left" bash -c '! docker exec ckne-control-plane ip route show type blackhole | grep -q .'
expect_ok "no DROP rule for the server left" bash -c "! docker exec ckne-worker iptables -S FORWARD | grep -q -- '-d $ip/32.*DROP'"
finish
