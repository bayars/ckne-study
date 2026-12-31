## What solve changed, and why

**Change 1:** InferencePool `models` selecting `app=model-server` on port 8000, with `epp` as endpoint picker.
**Why:** the pool tells the gateway which pods exist and whom to ask for the choice.

**Change 2:** Gateway `inference` and an HTTPRoute whose backend is the **InferencePool**, timeout 300s.
**Why:** pointing at a Service would give ordinary load balancing; generations outlast default timeouts.

**Avoid mistakes**
- `backendRefs` needs `group: inference.networking.k8s.io` and `kind: InferencePool`.
- The picker must be configured for the same pool name.
- Check the route's `ResolvedRefs` before debugging the model servers.
