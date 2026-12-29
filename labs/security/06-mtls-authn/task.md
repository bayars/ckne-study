# Mutual TLS with Istio ambient

`bank/teller` and `outside/stranger` can both call `http://ledger.bank` in plain text.

- Put namespace `bank` into the ambient mesh (no sidecars, no pod restarts).
- Require mTLS for every workload in `bank`.
- `teller` must still get 200; `stranger` (not in the mesh) must be refused.
