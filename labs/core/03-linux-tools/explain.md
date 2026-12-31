## What solve changed, and why

**Change 1:** removed a `blackhole` route for the server pod on the control-plane node.
**Why:** it silently discarded the client's packets before they left the node. A `/32` is more specific than
the node's `/24` route, so it won.
**Find it:** `ip route get <server IP>` on that node answers with an error instead of a next hop.

**Change 2:** deleted a `DROP` rule in the worker's `FORWARD` chain for TCP port 80.
**Why:** packets reached the worker and were dropped before the pod's veth.
**Find it:** `iptables -vnL FORWARD` shows the rule's packet counter rising; `tcpdump` sees the SYN arrive
on `eth0` and never on the pod's veth.

**Avoid it next time**
- After fixing one fault, **test again**: there was a second one behind it.
- Change the node only where the evidence points; do not flush whole tables, which breaks Services and the CNI.
- Locate first (which hop loses the SYN?), then ask why at that hop.
