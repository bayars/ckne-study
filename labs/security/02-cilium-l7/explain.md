## What solve changed, and why

**Change:** CiliumNetworkPolicy `store-l7`: from `reader`, port 80, only `GET /public`.
**Why:** the HTTP rule sends the port through Envoy, which answers 403 to other requests. `other` matches no
allow rule, so it is dropped at L4 and times out.

**Avoid mistakes**
- Put the `http` rule under the port in `toPorts`.
- `path` is a regular expression; `/public` does not allow `/public/x`.
- Test all three cases: allowed, 403, timeout.
