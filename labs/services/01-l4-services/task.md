# Expose a Service to the outside (namespace `front`)

Deployment `portal` has 2 replicas. The host `ckne-ext-outsider` sits on the node network
(`docker exec ckne-ext-outsider curl ...`).

1. Make Service `portal` type `LoadBalancer`. An IP pool already exists. The IP must answer
   from the outsider host: announce it with Cilium L2 announcements on interface `eth0`.
2. Add NodePort Service `portal-direct` for the same pods where the backend sees the client's
   real source IP. (L2 announcements do not support `externalTrafficPolicy: Local`, so keep
   `portal` itself on `Cluster`.)
3. Requests from one client must keep hitting the same pod.
4. Add a headless Service `portal-headless` that returns the pod IPs in DNS.
