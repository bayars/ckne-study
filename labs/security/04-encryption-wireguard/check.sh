source "$ROOT/lib/assert.sh"
agents() { kubectl get pod -n kube-system -l k8s-app=cilium -o name; }
all_wg() { local p n=0; for p in $(agents); do kubectl exec -n kube-system "$p" -c cilium-agent -- cilium-dbg encrypt status | grep -q 'Encryption: *Wireguard' || return 1; n=$((n+1)); done; [ $n -eq 2 ]; }
node_enc() { local p; p=$(kubectl get pod -n kube-system -l k8s-app=cilium --field-selector spec.nodeName=ckne-worker -o name); kubectl exec -n kube-system "$p" -c cilium-agent -- cilium-dbg status | grep -q 'NodeEncryption: *Enabled'; }
# True when a marker sent pod-to-pod is NOT readable on the worker's eth0.
hidden() {
  local ip marker=secret-$RANDOM$RANDOM cap=$STATE/cap.txt
  ip=$(kubectl get pod server -n vault -o jsonpath='{.status.podIP}')
  docker run --rm --name ckne-ext-sniff --label ckne=ext --net container:ckne-worker nicolaka/netshoot timeout 8 tcpdump -i eth0 -A -nn -l >"$cap" 2>/dev/null & local s=$!
  sleep 3
  kubectl exec -n vault client -- curl -s -m 3 -o /dev/null "http://$ip/$marker" || { wait $s; return 1; }
  wait $s
  [ -s "$cap" ] && ! grep -q "$marker" "$cap"
}
docker image inspect nicolaka/netshoot >/dev/null 2>&1 || docker pull -q nicolaka/netshoot >/dev/null
expect_ok "WireGuard active on both nodes" all_wg
expect_ok "node encryption enabled on worker" node_enc
expect_ok "pod traffic unreadable on the wire, and still delivered" hidden
finish
