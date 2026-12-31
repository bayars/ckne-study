## What solve changed, and why

**Change 1:** enabled Cluster Mesh in both clusters and connected them.
**Why:** each side then learns the other's services, endpoints and identities.

**Change 2:** annotated `echo` in **both** clusters with `service.cilium.io/global: "true"`.
**Why:** services with the same name and namespace then share one backend list, so east keeps answering
when its own pods are gone.

**Avoid mistakes**
- Prerequisites: different cluster names and IDs, different pod CIDRs, a shared CA.
- Run `cilium clustermesh status --wait` before testing.
- Annotating only one side does not make the Service global.
