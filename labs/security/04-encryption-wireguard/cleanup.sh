if helm get values cilium -n kube-system --kube-context kind-ckne | grep -q '^encryption:'; then
  helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne \
    --reuse-values --set encryption.enabled=false --set encryption.nodeEncryption=false >/dev/null
  kubectl -n kube-system rollout restart ds/cilium
  kubectl -n kube-system rollout status ds/cilium --timeout=300s
fi
