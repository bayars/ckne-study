## What solve changed, and why

**Change:** one fix per task.
**Why:** each item names the fault and the lab that teaches it.

1. Recreated `stock` without the init container that added an iptables DROP inside the pod. (`core/03`)
2. `clerk` recreated with `dnsPolicy: ClusterFirst`. (`core/04`)
3. `pricing` selector and `targetPort` corrected. (`services/04`)
4. NodePort 30080 with `externalTrafficPolicy: Local` keeps the source IP. (`services/01`)
5. One line added to the CoreDNS `hosts` block. (`services/03`)
6. Gateway and route: header rule to `beta`, default to `stable`, response header on both. (`services/06`)
7. Readiness probe port fixed; PDB `maxUnavailable: 1`. (`services/04`, `services/05`)
8. Egress gateway policy for `t8` via a labelled node. (`advanced/03`)
9. BGP: cluster, peer and advertisement resources; Service IPs only. (`advanced/02`)
10. `namespaceSelector` and `podSelector` in **one** list item (AND). (`security/01`)
11. L7 policy: `GET /manual` only. (`security/02`)
12. DNS rule plus `toFQDNs`. (`security/03`)
13. Issuer, Certificate, HTTPS listener. (`security/05`)
14. Recorded `bravo`, seen in Hubble drops. (`observability/03`)
15. Hubble `drop` and `flow` metrics with `--reuse-values`. (`observability/01`)

**Avoid repeating mistakes:** for each task you lost, run that lab again tomorrow without notes.
