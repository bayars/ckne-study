helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne --reuse-values \
  --set hubble.metrics.enabled='{dns,tcp,flow,drop:sourceContext=pod;destinationContext=pod}' >/dev/null
kubectl -n kube-system rollout restart ds/cilium; kubectl -n kube-system rollout status ds/cilium --timeout=300s
kubectl create cm answer -n monitoring --from-literal=culprit=crawler-7
