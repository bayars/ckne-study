# Audit traffic with logs (namespace `audit`)

1. Make Cilium log every DNS query made by pods in `audit` (a DNS-aware
   `CiliumNetworkPolicy` named `dns-audit`). Nothing that works today may stop working.
2. From the Hubble flows, find
   - the pod looking up a suspicious domain
   - the pod being refused by `payments`
3. Record both:
   `kubectl create cm answer -n audit --from-literal=exfil=<pod> --from-literal=denied=<pod>`

`kubectl -n kube-system exec <cilium pod on the worker> -c cilium-agent -- hubble observe -n audit ...`
