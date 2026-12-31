## What solve changed, and why

**Change 1:** labelled node `ckne-worker` with `egress-node=true`.
**Change 2:** a `CiliumEgressGatewayPolicy` for namespace `payments`, destination the bank's `/32`.
**Why:** matching traffic is tunnelled to the labelled node and leaves with its address, which the bank allows.
Other namespaces and destinations are untouched.

**Avoid mistakes**
- Keep `destinationCIDRs` narrow.
- It needs `egressGateway.enabled`, BPF masquerading and kube-proxy replacement (already on here).
- It routes, it does not permit: network policy still applies.
- Verify at the far end: the server reports the source address it saw.
