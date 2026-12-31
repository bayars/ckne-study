## What solve changed, and why

**Change 1:** Helm upgrade: `kubeProxyReplacement=true`, `k8sServiceHost=ckne-control-plane`, `k8sServicePort=6443`.
**Why:** Cilium takes over Services, and needs a direct API server address because the `kubernetes`
ClusterIP was implemented by kube-proxy.

**Change 2:** deleted the kube-proxy DaemonSet and ConfigMap.
**Why:** two implementations would compete, and `kubeadm upgrade` reinstalls it if the ConfigMap remains.

**Change 3:** removed the `KUBE` iptables rules on each node, then restarted Cilium.
**Why:** rules outlive the process that wrote them.

**Avoid mistakes**
- Set the API server address **before** removing kube-proxy, never after.
- Verify with `cilium-dbg status | grep KubeProxyReplacement` on each agent, then test ClusterIP and NodePort.
- Do it in a maintenance window: existing connections can break.
