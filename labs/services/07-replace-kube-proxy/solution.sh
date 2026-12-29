set -e
helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne --reuse-values \
  --set kubeProxyReplacement=true --set k8sServiceHost=ckne-control-plane --set k8sServicePort=6443 >/dev/null
kubectl -n kube-system delete ds kube-proxy
kubectl -n kube-system delete cm kube-proxy
for n in ckne-control-plane ckne-worker; do docker exec "$n" sh -c 'iptables-save | grep -v KUBE | iptables-restore'; done
kubectl -n kube-system rollout restart ds/cilium deploy/cilium-operator
kubectl -n kube-system rollout status ds/cilium --timeout=600s
