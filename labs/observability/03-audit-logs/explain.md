## What solve changed, and why

**Change 1:** CiliumNetworkPolicy `dns-audit` with a DNS rule and `enableDefaultDeny: false` for both directions.
**Why:** the DNS rule sends queries through Cilium's proxy so names are logged; turning default deny off
means nothing that worked stops working.

**Change 2:** recorded `batch` (looks up `data.exfil-drop.test`) and `reporting` (refused by `payments`).
**Why:** read from `hubble observe -n audit`, `--protocol dns` and `--verdict DROPPED`.

**Avoid mistakes**
- Without `enableDefaultDeny: false`, this policy would block all other egress.
- Run Hubble on the agent of the node where the pod runs, or use Relay.
- Flows are a ring buffer: collect evidence soon, or export it.
