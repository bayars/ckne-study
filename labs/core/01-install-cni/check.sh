source "$ROOT/lib/assert.sh"
ready() { [ "$(kubectl get nodes --no-headers | grep -cw Ready)" -eq 2 ]; }
pools() { kubectl get ippools.crd.projectcalico.org -o jsonpath='{range .items[*]}{.spec.cidr} {.spec.vxlanMode}{"\n"}{end}' 2>/dev/null; }
cidr() { pools | grep -qx '10.244.0.0/16 Always'; }
cross() {
  kubectl apply -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: ck-server, labels: {ck: server}}
spec:
  nodeName: ckne-worker
  containers: [{name: w, image: nginx:1.29-alpine}]
---
apiVersion: v1
kind: Pod
metadata: {name: ck-client}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: c, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
  kubectl wait --for=condition=Ready pod/ck-server pod/ck-client --timeout=150s >/dev/null || return 1
  local ip; ip=$(kubectl get pod ck-server -o jsonpath='{.status.podIP}')
  [[ $ip == 10.244.* ]] && kubectl exec ck-client -- curl -sf -m 3 "http://$ip" >/dev/null
}
expect_ok "both nodes Ready" ready
expect_ok "IP pool is 10.244.0.0/16 with VXLAN mode Always" cidr
cidr || echo "        found (cidr, vxlanMode): $(pools | paste -sd';' -)    Always = encapsulation VXLAN; CrossSubnet = VXLANCrossSubnet"
if ready; then expect_ok "cross-node pod traffic with a pool address" cross; else _report 1 "cross-node pod traffic with a pool address"; fi
finish
