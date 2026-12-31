## What solve changed, and why

**Change 1:** certificate `dnsNames` from `shop.example.test` to `shop.lab.test`.
**Why:** clients check the requested name against the certificate's SAN list.

**Change 2:** listener `certificateRefs` from `shop-cert` to `shop-tls`.
**Why:** it must name the Secret the Certificate writes (`secretName`), not the Certificate.

**Change 3:** ReferenceGrant in `certs` allowing Gateways in `edge` to read that Secret.
**Why:** cross-namespace references need the owner's consent; the grant lives with the Secret.

**Avoid them**
- Read the listener's `ResolvedRefs` condition first.
- Test with `curl --cacert`, never only `-k`, which hides a wrong name or issuer.
