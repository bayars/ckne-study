# install_calico (needs lib/cluster.sh for retry): Tigera operator + one IP pool matching the cluster pod CIDR.
install_calico() {
  retry kubectl apply --server-side --force-conflicts -f "$(manifest "https://raw.githubusercontent.com/projectcalico/calico/$CALICO_VERSION/manifests/operator-crds.yaml")" >/dev/null || return 1
  retry kubectl apply --server-side --force-conflicts -f "$(manifest "https://raw.githubusercontent.com/projectcalico/calico/$CALICO_VERSION/manifests/tigera-operator.yaml")" >/dev/null
  kubectl apply -f - <<'EOF'
apiVersion: operator.tigera.io/v1
kind: Installation
metadata: {name: default}
spec:
  calicoNetwork:
    ipPools:
    - {name: default-ipv4-ippool, cidr: 10.244.0.0/16, blockSize: 26, encapsulation: VXLAN, natOutgoing: Enabled}
EOF
  local i; for i in $(seq 60); do kubectl get ds calico-node -n calico-system >/dev/null 2>&1 && break; sleep 5; done
  kubectl rollout status ds/calico-node -n calico-system --timeout=400s
  kubectl wait --for=condition=Ready nodes --all --timeout=300s
  kubectl rollout status deploy/coredns -n kube-system --timeout=240s
}
