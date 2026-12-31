## What solve changed, and why

**Change 1:** set `mode: nftables` in ConfigMap `kube-proxy` and restarted the DaemonSet.
**Why:** kube-proxy reads its configuration at start, so editing the ConfigMap alone changes nothing.

**Change 2:** recorded `backends=3`, then scaled `echo` to 5.
**Why:** the rules follow the EndpointSlice; after scaling there are five targets without any edit by you.

**Avoid mistakes**
- Confirm on **every** node: `curl localhost:10249/proxyMode`.
- In nftables mode look with `nft list table ip kube-proxy`; `iptables-save` no longer shows the Service.
- Replace only the `mode:` line; the ConfigMap holds a whole configuration file.
