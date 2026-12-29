# IPAM and pod CIDR allocation (Calico)

1. Create IP pool `finance-pool`, CIDR `10.245.0.0/24`, block size `/28`, VXLAN, NAT outgoing.
2. Every pod in namespace `finance` must get an address from it (no per-pod annotations).
3. Run Deployment `ledger` (image `nginx:1.29-alpine`, 3 replicas) in `finance`.
4. Pods elsewhere keep using the default pool.
5. Record how many addresses one block of `finance-pool` holds:
   `kubectl create cm answer -n finance --from-literal=block-size=N`

`kubectl get ippools.crd.projectcalico.org,blockaffinities.crd.projectcalico.org`
