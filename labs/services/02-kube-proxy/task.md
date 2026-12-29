# kube-proxy data plane (namespace `kp`)

1. Find which mode kube-proxy runs in.
2. Switch it to `nftables` and make the change take effect on every node.
3. On node `ckne-worker`, find the rules for Service `kp/echo`. Write the number of
   backends you see into a ConfigMap: `kubectl create cm answer -n kp --from-literal=backends=N`
4. Scale `echo` to 5, watch the rules change.
