# Appendix C: Self-test

Answer out loud, then check. If you cannot explain **why**, reread that booklet section.

1. Why can you often not ping a ClusterIP that answers on TCP?
2. What does `externalTrafficPolicy: Local` change, and what can go wrong?
3. A pod is deleted and a few requests fail although readiness probes are set. Why?
4. Your HTTPRoute references a Service in another namespace and gets `RefNotPermitted`. Where does the ReferenceGrant go?
5. A `toFQDNs` rule allows nothing. What is probably missing?
6. Which part of Istio ambient enforces "only GET"? What happens if the rule reaches only ztunnel?
7. WireGuard is enabled. Is traffic between two pods on one node encrypted?
8. Why must Cluster Mesh clusters have different pod CIDRs?
9. BGP is `established` but the router has no route to your LoadBalancer IP. Name two causes.
10. Why is round robin a poor choice for LLM replicas?
11. A trace shows three separate single-service traces for one request. Why?
12. `hubble_dns_queries_total` is empty although DNS metrics are enabled. Why?
13. How many pod addresses does a Calico `/26` block hold?
14. Why does a Multus `net1` interface not show up in Service endpoints?
15. You replace kube-proxy with Cilium. Why must you give it the API server address?

## Answers
1. The address exists only in forwarding rules for the Service's ports; no interface owns it (IPVS mode is the exception).
2. Only nodes with a ready backend serve the traffic and the client IP is kept. Nodes without one drop it, and load can be uneven.
3. SIGTERM and endpoint removal happen in parallel. Add a `preStop` sleep.
4. In the namespace of the Service being referenced.
5. The DNS rule (`rules.dns`), so Cilium never learns the name's addresses.
6. The waypoint. ztunnel cannot evaluate HTTP attributes and skips them: this `ALLOW` rule then never matches, so traffic is denied. An L7-only `DENY` at ztunnel would let traffic **through**.
7. No. It never leaves the node.
8. Packets are addressed to remote pod IPs; overlapping ranges make them ambiguous.
9. The advertisement's `selector` does not match the Service, or the peer config's `advertisements.matchLabels` does not select the advertisement.
10. Request cost varies hugely, and replicas differ in queue length and cached prompt prefixes.
11. An application is not copying the `traceparent` header to its outgoing requests.
12. No DNS L7 rule sends queries through Cilium's DNS proxy.
13. 64.
14. Kubernetes knows only the pod's primary IP.
15. Without kube-proxy nothing translates the `kubernetes` ClusterIP until Cilium itself is running.
