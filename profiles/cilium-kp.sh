# 1 control plane + 1 worker, Cilium installed NEXT TO kube-proxy (the starting point of a migration).
profile_create() {
  kind_up ckne "$ROOT/profiles/kind-bare.yaml" || return 1
  retry helm upgrade --install cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" --kube-context kind-ckne -n kube-system \
    --set kubeProxyReplacement=false --set ipam.mode=kubernetes --set operator.replicas=1 >/dev/null || return 1
  kubectl -n kube-system rollout status ds/cilium --timeout=600s || return 1
  kubectl wait --for=condition=Ready nodes --all --timeout=600s || return 1
  kubectl -n kube-system rollout status deploy/coredns --timeout=600s
}
