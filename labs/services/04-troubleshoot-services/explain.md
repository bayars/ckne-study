## What solve changed, and why

**Change (alpha):** selector `app: alfa` to `app: alpha`.
**Why:** a typo matched no pod, so there were no endpoints. Seen in `kubectl get endpointslice`.

**Change (beta):** `targetPort` 8080 to 80.
**Why:** endpoints existed but nothing listened on 8080: "connection refused".

**Change (gamma):** readiness probe port 81 to 80.
**Why:** pods ran but were never Ready, so they received no traffic. `kubectl get pod` showed `0/1`.

**Change (delta):** `internalTrafficPolicy: Local` to `Cluster`.
**Why:** `Local` uses only endpoints on the caller's node; `delta` runs on the other one, so it timed out.

**Avoid them**
- One order for every Service: endpoints, pod readiness, `targetPort`, traffic policy.
- Use named ports so `targetPort` cannot drift from the container port.
- A rollout that never becomes Ready is a signal; check `kubectl rollout status`.
