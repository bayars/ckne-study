## What solve changed, and why

**Change:** one fix per task.
**Why:** each item names the fault and the lab that teaches it.

1. NetworkAttachmentDefinition and an annotated pod. (`core/05`)
2. Removed a blackhole route on the control-plane node. (`core/03`)
3. kube-proxy `mode: nftables` and a restart. (`services/02`)
4. CoreDNS `rewrite` and `log`. (`services/03`)
5. `targetPort` of `red` and `internalTrafficPolicy` of `blue`. (`services/04`)
6. `trafficDistribution`, PDB, `maxUnavailable: 0`. (`services/05`)
7. InferencePool `pool`, Gateway and route. (`advanced/01`)
8. Ambient enrolment and `STRICT`. (`security/06`)
9. Waypoint and AuthorizationPolicy. (`security/07`)
10. NetworkPolicy allowing only `app`. (`security/01`)
11. Waypoint label and `Telemetry`; slow service `inventory`. (`observability/02`)
12. Caller `indexer`, read from ztunnel access logs. (`observability/03`)

**Avoid repeating mistakes:** for each task you lost, run that lab again tomorrow without notes.
