# Cross-cluster discovery and load balancing

Clusters `kind-ckne-east` and `kind-ckne-west` each run Service `global/echo`, answering with
the cluster name. Use `export KUBECONFIG=$PWD/.kubeconfig` and `./bin/cilium`.

1. Connect the clusters with Cilium Cluster Mesh (service type NodePort is fine).
2. Make `echo` a global Service, so a client in east is served by both clusters.
3. It must keep answering if every `echo` pod in east disappears.
