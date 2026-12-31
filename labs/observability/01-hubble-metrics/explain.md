## What solve changed, and why

**Change 1:** Helm upgrade enabling `dns`, `tcp`, `flow` and `drop` metrics, with pod names on drops; restarted Cilium.
**Why:** Hubble metrics are off by default, and agents read the setting at start.

**Change 2:** recorded `crawler-7`.
**Why:** `sum by (source) (rate(hubble_drop_total[5m]))` shows it: the policy on `catalog` allows only `cart` and `search`.

**Avoid mistakes**
- Use `--reuse-values`, or the upgrade drops existing settings.
- Without `sourceContext=pod` you know drops happen but not whose.
- Query a `rate()`, not the raw counter.
