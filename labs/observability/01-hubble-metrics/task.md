# Network health from metrics

Something in namespace `market` keeps failing to reach `catalog`.

1. Enable Hubble metrics on the Cilium Helm release (`kube-system/cilium`) for DNS, TCP,
   flows and drops, with source and destination **pod** context on drops. Keep existing values.
   Prometheus in `monitoring` already scrapes port 9965 on every node.
2. Using PromQL, find which pod's traffic is being dropped:
   `kubectl -n monitoring port-forward deploy/prometheus 9090`
3. Record it: `kubectl create cm answer -n monitoring --from-literal=culprit=<pod name>`
