source "$ROOT/lib/assert.sh"
agents() { kubectl get pod -n kube-system -l k8s-app=cilium -o name; }
replaced() { local p n=0; for p in $(agents); do kubectl exec -n kube-system "$p" -c cilium-agent -- cilium-dbg status | grep -qE 'KubeProxyReplacement: +True' || return 1; n=$((n+1)); done; [ $n -eq 2 ]; }
clean() { local n r; for n in ckne-control-plane ckne-worker; do r=$(docker exec "$n" iptables-save) || return 1; ! grep -qE 'KUBE-(SVC|SEP|NODEPORTS|FORWARD|SERVICES|PROXY)' <<<"$r" || return 1; done; }
nodeport() { local ip port; ip=$(kubectl get node ckne-worker -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' | awk '{print $1}'); port=$(kubectl get svc shop-np -n kpr -o jsonpath='{.spec.ports[0].nodePort}'); docker exec ckne-control-plane curl -sf -m 3 "http://$ip:$port" | grep -q '^shop'; }
expect_ok "kube-proxy DaemonSet and ConfigMap removed" bash -c 'o=$(kubectl get ds,cm -n kube-system -o name) && ! grep -qE "/kube-proxy$" <<<"$o"'
expect_ok "Cilium replaces kube-proxy on both nodes" replaced
expect_ok "no kube-proxy rules left on the nodes" clean
expect_ok "ClusterIP works" kubectl exec -n kpr tester -- curl -sf -m 3 http://shop
expect_ok "NodePort works" nodeport
finish
