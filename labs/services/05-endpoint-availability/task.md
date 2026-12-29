# Keep endpoints available (namespace `ha`)

`shop` starts slowly and every rollout causes an outage.

- A `kubectl rollout restart deploy/shop -n ha` must not fail a single request.
- Voluntary disruption must never leave fewer than 2 pods available.
- Endpoints should prefer callers in the same zone (`trafficDistribution`).
