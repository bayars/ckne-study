## What solve changed, and why

**Change 1:** labelled namespace `trace` to use the waypoint.
**Why:** the waypoint was deployed but unused; only it creates HTTP spans in ambient mode.

**Change 2:** a `Telemetry` resource enabling provider `jaeger` at 100%.
**Why:** defining the provider in the mesh configuration does not switch tracing on.

**Change 3:** recorded `inventory`.
**Why:** it has the largest **own** time; the callers are long only because they wait.

**Avoid mistakes**
- Deployed is not used: check the `use-waypoint` label.
- Lower sampling again after debugging.
- Applications must forward `traceparent`, or traces break apart.
