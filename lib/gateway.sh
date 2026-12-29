# LoadBalancer IPs for Cilium Gateways and Services, taken from the top of the kind subnet.
lb_pool() {
  local net; net=$(docker network inspect kind -f '{{range .IPAM.Config}}{{.Subnet}} {{end}}' | tr ' ' '\n' | grep -F . | head -1)
  local p; p=$(cut -d. -f1-2 <<<"$net")
  kubectl apply -f - <<EOF
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata: {name: lab-pool}
spec:
  blocks: [{start: "$p.255.200", stop: "$p.255.250"}]
EOF
}
cert_manager() {
  kubectl apply -f "$(manifest "https://github.com/cert-manager/cert-manager/releases/download/$CERT_MANAGER_VERSION/cert-manager.yaml")" >/dev/null
  kubectl wait --for=condition=Available deploy --all -n cert-manager --timeout=600s >/dev/null
}
