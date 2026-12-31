## What solve changed, and why

**Change:** added three plugins to the `.:53` block of the Corefile, then restarted CoreDNS.

    log
    rewrite name exact api.legacy.local api.dnslab.svc.cluster.local
    hosts {
      10.99.0.10 db.corp.test
      fallthrough
    }

**Why:** `log` records each query. `rewrite` looks up the Service under the hood and returns the answer under
the name the client asked for. `hosts` answers the one static name; `fallthrough` passes every other name on.

**Avoid mistakes**
- Without `fallthrough`, names not listed in `hosts` stop resolving, including cluster names.
- Back up first: `kubectl get cm coredns -n kube-system -o yaml > coredns.bak`.
- After the change read the CoreDNS logs, then test a cluster name **and** an external one.
- Keep `fallthrough` and `}` on separate lines.
