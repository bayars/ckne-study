# Egress gateway

The external bank server (IP printed above, also in `.state/bank-ip`) answers with the source
IP it sees, and its owner only allows the IP of node `ckne-worker`.

Make traffic from namespace `payments` to the bank leave the cluster through `ckne-worker`,
even though the pod runs on the control plane. Other namespaces must not change.
