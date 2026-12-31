## What solve changed, and why

**Change 1:** added a readiness probe.
**Why:** `shop` needs 8 seconds to start. Without a probe it was "ready" immediately and received requests too early.

**Change 2:** `maxUnavailable: 0`, `maxSurge: 1` (was `maxUnavailable: 100%`).
**Why:** old pods stay until a new one is Ready.

**Change 3:** a `preStop` sleep of 8 seconds with a 20 second grace period.
**Why:** endpoint removal and SIGTERM happen at the same time. The sleep keeps the old pod serving while
nodes update their rules.

**Change 4:** PodDisruptionBudget `minAvailable: 2`, and `trafficDistribution: PreferSameZone`.
**Why:** the budget limits drains (not rollouts); the preference keeps traffic near the caller.

**Avoid it:** ship every Deployment with readiness, `maxUnavailable: 0` and `preStop`; test a rollout while
sending traffic. The grace period must be longer than the sleep.
