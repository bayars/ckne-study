# CKNE mock exam 2 — 120 minutes, 100 points, pass mark 67

`export KUBECONFIG=$PWD/.kubeconfig`. Namespace mN belongs to task N. Istio ambient is installed.
Allowed docs: kubernetes.io/docs and /blog, docs.cilium.io, istio.io/latest/docs.

1. (8) `m1`: Multus is installed. Create NetworkAttachmentDefinition `storage` (bridge `br-st`, host-local
   `172.31.0.0/24`) and pod `agent` (image `busybox:1.37`, `sleep infinity`) with interface `net1` on it.
2. (7) `m2`: pod `client` cannot reach pod `server` by IP. Fix the node-level cause.
3. (6) Switch kube-proxy to `nftables` mode on all nodes.
4. (6) Make `api.shop.example` resolve to Service `m4/api`, and enable DNS query logging.
5. (6) `m5`: pod `caller` must reach both `red` and `blue`. Do not move pods.
6. (7) `m6`: Service `shop` must prefer same-zone endpoints, and drains must always leave 2 pods available.
   Make `rollout` keep all 3 replicas available while it runs.
7. (20) `llm`: create InferencePool `pool` for pods `app=model-server` (port 8000, endpoint picker Service `epp`
   port 9002), Gateway `ai` (class `istio`, HTTP 80, service type ClusterIP) and an HTTPRoute sending
   `/v1/completions` to the pool.
8. (8) `m8`: enrol in the ambient mesh and require mTLS. Clients outside the mesh must be refused.
9. (10) `m9`: only ServiceAccount `buyer` may `GET` Service `api`; everything else is denied.
10. (7) `m10`: only pod `app` may connect to `db` on TCP 80.
11. (9) `trace`: requests are slow. Send the namespace through its waypoint, enable tracing (provider
    `jaeger`, 100%), and record the slow service: `kubectl create cm answer -n trace --from-literal=slow=<svc>`
12. (6) `m12`: something calls `secrets` constantly. Find it in the mesh logs:
    `kubectl create cm answer -n m12 --from-literal=caller=<pod>`
