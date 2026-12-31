## What solve changed, and why

**Change:** Helm: `encryption.enabled=true`, `type=wireguard`, `nodeEncryption=true`; restarted Cilium.
**Why:** agents create `cilium_wg0` and exchange keys only after restarting. Traffic between nodes is then
UDP 51871 and unreadable.

**Avoid mistakes**
- `--reuse-values`, then restart; status alone is not proof, capture with `tcpdump`.
- Pods on the same node stay unencrypted by design.
- Expect a smaller MTU.
