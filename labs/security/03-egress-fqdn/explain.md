## What solve changed, and why

**Change 1:** policy `partner-only` in `billing`: DNS to kube-dns with a `dns` rule, and `toFQDNs` on port 80.
**Why:** Cilium learns a domain's addresses by watching DNS answers.

**Change 2:** cluster-wide `deny-legacy` with `egressDeny` and default deny switched off.
**Why:** a deny beats every allow, and without default deny other traffic keeps working.

**Avoid mistakes**
- `toFQDNs` without the DNS rule allows nothing.
- A cluster-wide policy with `endpointSelector: {}` can cut off everything; check `enableDefaultDeny`.
- A CIDR deny follows the address, not the name; if the address changes, update it.
