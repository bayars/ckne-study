## What solve changed, and why

**Change 1:** labelled Service `site-lb` with `advertise=bgp`.
**Why:** the advertisement selects Services by label.

**Change 2:** `CiliumBGPClusterConfig` (local ASN 65001, peer the router, ASN 65000).
**Change 3:** `CiliumBGPPeerConfig` (IPv4 unicast, advertisements labelled `advertise: bgp`).
**Change 4:** `CiliumBGPAdvertisement` (pod CIDR, and LoadBalancer IPs of the labelled Service).
**Why:** they form a chain: who to talk to, how, and what to announce.

**Avoid mistakes**
- Session not established: peer address, both ASNs, TCP 179.
- Established but no routes: the `advertisements.matchLabels` label does not match the advertisement's label.
- Verify on the router, not only in the cluster: `vtysh -c 'show ip route'`.
