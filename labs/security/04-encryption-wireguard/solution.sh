helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne \
  --reuse-values --set encryption.enabled=true --set encryption.type=wireguard --set encryption.nodeEncryption=true >/dev/null
kubectl -n kube-system rollout restart ds/cilium
kubectl -n kube-system rollout status ds/cilium --timeout=300s
