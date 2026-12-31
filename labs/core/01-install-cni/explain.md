## What solve changed, and why

**Change:** applied the Calico CRDs and the Tigera operator, then an `Installation` resource with one IP pool:
`10.244.0.0/16`, `blockSize: 26`, `encapsulation: VXLAN`, `natOutgoing: Enabled`.
**Why:** without a CNI the runtime has no configuration, so nodes stay `NotReady` and CoreDNS stays `Pending`.
The operator turns the `Installation` into the `calico-node` DaemonSet and the IP pool.

**Why "VXLAN" and not "VXLANCrossSubnet":** the Calico quickstart uses `VXLANCrossSubnet`, which wraps packets
only between nodes in **different** subnets. Your two nodes share a subnet, so nothing is encapsulated.
The task asks for VXLAN, so the check wants `VXLAN` (`kubectl get ippools` shows `Always`).

**Change (only matters if you installed it yourself):** created the `APIServer` resource.
**Why:** the operator can create pools without it, but cannot **change** an existing one. Your `Installation`
would say `VXLAN` while the pool stayed `CrossSubnet`, and `kubectl get tigerastatus` shows `ippools` degraded:
"Unable to modify IP pools while Calico API server is unavailable".

**Why solve applies with `--server-side --force-conflicts`:** if you installed the operator yourself with
`kubectl create`, those fields belong to `kubectl-create`, and a plain server-side apply refuses with
"conflict". The flag makes the new apply take them over.

**Avoid it next time**
- Install one way and stay with it: `kubectl apply --server-side -f ...` for the operator, then `apply` again to change it.
- Read the `encapsulation` line of any quickstart manifest before applying, and compare it with the task.
- Change pool settings in the `Installation` (`kubectl edit installation default`), with the `APIServer`
  deployed, then confirm with `kubectl get tigerastatus` and `kubectl get ippools`.
- The pool CIDR must match the cluster's pod CIDR: `kubectl get nodes -o jsonpath='{.items[*].spec.podCIDR}'`.
