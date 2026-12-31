## What solve changed, and why

**Change 1:** Gateway `infra/main` with `allowedRoutes` selecting namespace `app`.
**Why:** by default a listener accepts routes from its own namespace only.

**Change 2:** an HTTPRoute with four rules: header `x-canary` to `v2`; `/old` redirect 301; `/api` with the
prefix rewritten and a response header; everything else split 80/20.
**Why:** each requirement is one rule. The most specific match wins, not the order written: a longer path
(`/api`, `/old`) beats the header-only rule, which applies to other paths.

**Avoid mistakes**
- Read `kubectl get httproute -n app -o yaml`: `status.parents` shows `Accepted` and `ResolvedRefs`.
- `parentRefs` needs `namespace: infra` here.
- Redirect rules have no `backendRefs`.
- Weights are relative; test a split with many requests.
