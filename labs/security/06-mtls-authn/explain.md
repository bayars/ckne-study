## What solve changed, and why

**Change 1:** labelled `bank` with `istio.io/dataplane-mode=ambient`.
**Why:** ztunnel then carries its traffic over mTLS, without restarting pods.

**Change 2:** `PeerAuthentication` `STRICT` in `bank`.
**Why:** `stranger` sends plain text from outside the mesh and is now refused.

**Avoid mistakes**
- Enrol first, then require STRICT, so clients do not break in between.
- List plain-text clients (monitoring, probes from other namespaces) before switching.
