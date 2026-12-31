## What solve changed, and why

**Change 1:** a waypoint Gateway and the `use-waypoint` label on the namespace.
**Why:** HTTP methods are visible only to an L7 proxy, and deploying it is not the same as using it.

**Change 2:** AuthorizationPolicy attached to Service `api`: `ALLOW` `GET` for the `buyer` ServiceAccount.
**Why:** an `ALLOW` policy denies everything it does not list, so `DELETE` and `auditor` get 403.

**Avoid mistakes**
- Use `targetRefs` for L7 rules; a `selector` policy goes to ztunnel, which skips HTTP attributes.
- The principal is `cluster.local/ns/<ns>/sa/<sa>`, without `spiffe://`.
- Check the policy's `status` and test both allowed and denied requests.
