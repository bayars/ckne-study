## What solve changed, and why

**Change 1:** `portal` became `type: LoadBalancer` with `sessionAffinity: ClientIP`.
**Why:** it gets an address from the pool, and one client keeps reaching the same pod.

**Change 2:** added `portal-direct`, a NodePort Service with `externalTrafficPolicy: Local`.
**Why:** `Local` avoids the second hop between nodes, so the source address is not rewritten.

**Change 3:** added a `CiliumL2AnnouncementPolicy` (interface `eth0`, worker nodes only).
**Why:** an assigned address is unreachable until a node answers ARP for it.

**Change 4:** added headless `portal-headless` (`clusterIP: None`).
**Why:** DNS then returns the pod addresses themselves.

**Avoid mistakes**
- `EXTERNAL-IP <pending>` means no pool; an address that times out means no announcement.
- Do not combine L2 announcements with `externalTrafficPolicy: Local`.
- Test from outside the cluster; an in-cluster test proves neither announcement nor source address.
