# Install and configure a CNI plugin

This cluster has no CNI. Nodes are `NotReady`. Install **Calico** with the Tigera operator so that:

- both nodes are Ready and CoreDNS runs
- pods get addresses from `10.244.0.0/16` (the cluster's pod CIDR), with VXLAN encapsulation for **all** traffic between nodes (not only across subnets)
- a pod on one node can reach a pod on the other

Docs: docs.tigera.io, "Quickstart for Calico on kind". Manifests are under
`https://raw.githubusercontent.com/projectcalico/calico/<version>/manifests/`.
