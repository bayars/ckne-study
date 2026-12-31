## What solve changed, and why

**Change 1:** added UDP 53 to `allow-dns`.
**Why:** it allowed TCP only, and normal DNS lookups use UDP.

**Change 2:** `api` ingress now allows `app: web` instead of `app: frontend`.
**Why:** no pod carries `frontend`, so web was never allowed in.

**Change 3:** `api` egress to `db` uses port 80 instead of 8080.
**Why:** policy ports are the pod's port, and `db` listens on 80.

**Avoid them**
- Always allow UDP **and** TCP 53 with egress policies.
- Copy labels from `kubectl get pod --show-labels`.
- Check both ends of each connection, and test what must still fail.
- `hubble observe --verdict DROPPED` names the direction that refused.
