# Replace kube-proxy with Cilium

This cluster runs Cilium **and** kube-proxy. Remove kube-proxy completely:

- Cilium handles all Service traffic (`KubeProxyReplacement: True` on every agent)
- no kube-proxy DaemonSet or ConfigMap, and none of its iptables rules (any table) left on the nodes
- Services `kpr/shop` (ClusterIP) and `kpr/shop-np` (NodePort) keep working

Look before you start:
`kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg status | grep KubeProxy`
and `docker exec ckne-worker iptables-save -t nat | grep -c KUBE-SVC`.
The Helm release is `cilium` in `kube-system`. The API server is `ckne-control-plane:6443`.
Docs: docs.cilium.io, "Kubernetes Without kube-proxy".
