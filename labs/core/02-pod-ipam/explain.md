## What solve changed, and why

**Change 1:** created IPPool `finance-pool` (`10.245.0.0/24`, `blockSize: 28`, VXLAN, NAT outgoing).
**Why:** a separate range gives the team's pods addresses that firewalls and logs can recognise.

**Change 2:** annotated the **namespace** with `cni.projectcalico.org/ipv4pools='["finance-pool"]'`.
**Why:** it applies to every pod created there, with no per-pod annotation.

**Change 3:** Deployment `ledger` created **after** the pool and annotation; ConfigMap `answer` says `16`.
**Why:** addresses are assigned when a pod is created. A `/28` block holds 2^(32-28) = 16.

**Avoid mistakes**
- Order matters: pool, annotation, then pods. Existing pods keep their old address until recreated.
- The annotation value is a JSON list inside a string; check the quoting with `kubectl get ns finance -o yaml`.
- A pool with `nodeSelector: all()` is also open to automatic assignment for other pods. Verify both sides:
  `kubectl get pod -A -o wide`.
- The CIDR must not overlap the pod, service or node networks.
