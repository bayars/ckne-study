helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne --reuse-values --set hubble.metrics.enabled=null >/dev/null
kubectl -n kube-system rollout restart ds/cilium >/dev/null
kubectl delete clusterrole,clusterrolebinding ckne-prometheus --ignore-not-found
