# 2. Service Networking and DNS (25%)

**The problem.** Pods are disposable. Each one gets a new address, and a Deployment may have three now and thirty in a minute. A client cannot keep a list. It needs one stable name that leads to whatever healthy pods exist right now.

Kubernetes solves this with four cooperating pieces:

```
 Service (stable name + virtual IP)
     |  selector
     v
 EndpointSlices (the addresses of matching pods, with their readiness)
     |  watched by
     v
 kube-proxy or Cilium on every node  ->  kernel rules / eBPF maps
 CoreDNS                             ->  DNS records
```

Keep these separate in your head. Nearly every Service fault is one of them being wrong while the others are fine.

## L4 Services

### What a Service is, and is not

A Service of type `ClusterIP` gives you a virtual address. **No program listens on it and no interface holds it.** It exists only as a rule on every node saying "a connection to this address and port goes to one of these". ("L4" means the rule balances TCP or UDP **connections**; it never reads HTTP.)

That explains two things that surprise people: `ping` to a ClusterIP often fails while TCP works, and you cannot `tcpdump` "the Service".

(The exception is IPVS mode, which binds ClusterIPs to a dummy interface, `kube-ipvs0`.)

### What happens when you create one

1. The API server assigns a ClusterIP from the service CIDR.
2. The **EndpointSlice controller** finds pods matching the selector and lists their IPs, with a `ready` condition taken from the readiness probe.
3. **kube-proxy** (or Cilium) on every node sees the Service and slices and writes rules.
4. **CoreDNS** sees them and can answer the name.

### What happens to one connection

A real Service with two pods, on a node running kube-proxy in iptables mode. Three layers of chains:

```
# 1. is it for this Service?
-A KUBE-SERVICES -d 10.96.241.105/32 -p tcp --dport 80 -j KUBE-SVC-NAORS542SGWC3E25

# 2. pick a backend: 50% chance for the first; whatever is left goes to the second
-A KUBE-SVC-NAORS542SGWC3E25 -m statistic --mode random --probability 0.50000000000 -j KUBE-SEP-7V3FDBBFULK5FYT2
-A KUBE-SVC-NAORS542SGWC3E25 -j KUBE-SEP-S6KRQM3Y3LYG6FRZ

# 3. rewrite the destination
-A KUBE-SEP-7V3FDBBFULK5FYT2 -p tcp -j DNAT --to-destination 10.244.1.6:80
-A KUBE-SEP-S6KRQM3Y3LYG6FRZ -p tcp -j DNAT --to-destination 10.244.1.7:80
```

The rewrite is **DNAT** (destination address translation), and it happens on the **client's** node, before routing. With three backends the probabilities would be 1/3, then 1/2 of the rest, then everything.

The kernel remembers the choice in **conntrack**, so later packets go to the same pod and replies are translated back:

```
tcp ESTABLISHED  src=10.244.1.8 dst=10.96.241.105 dport=80     <- what the client sent
                 src=10.244.1.7 dst=10.244.1.8    sport=80     <- where the reply really comes from
```

Read those two lines together: the client thinks it is talking to `10.96.241.105`; the packets come from `10.244.1.7`.

Because the choice is made **per connection**, a client that keeps one connection open (HTTP/2, gRPC) sends everything to one pod. That is the classic reason to add an L7 proxy.

### The types

Each type builds on the previous one.

```
ClusterIP     inside the cluster only
NodePort      + the same port (30000-32767) opened on every node
LoadBalancer  + an external address that leads to those nodes
Headless      no virtual IP at all: DNS returns the pod IPs, the client chooses
```

### externalTrafficPolicy: the source-address trade-off

```
Cluster (default)                          Local
client -> node A -> pod on node B          client -> node A -> pod on node A only
node A must rewrite the SOURCE too,        no second hop, no source rewrite:
or the reply would bypass it               the pod sees the real client
+ any node works, even spread              - nodes without a ready pod drop the traffic
- client IP is lost                        - uneven spread
```

`internalTrafficPolicy: Local` is the in-cluster version: only endpoints on the caller's node. If there are none, the connection fails.

Also: `sessionAffinity: ClientIP` keeps one client on one pod (timeout in `sessionAffinityConfig`).

### LoadBalancer without a cloud

On bare metal nothing assigns external addresses, so a LoadBalancer Service stays `<pending>`. With Cilium you need **two** things, and they fail differently:

| Piece | Resource | If missing |
|---|---|---|
| an address | `CiliumLoadBalancerIPPool` | `EXTERNAL-IP <pending>` |
| reachability | `CiliumL2AnnouncementPolicy` (ARP) or BGP | address assigned, but unreachable |

**L2 announcements are incompatible with `externalTrafficPolicy: Local`**: the elected node may have no backend and would drop the traffic. Use `Cluster` there. To keep the client IP, use BGP, a `NodePort` with `Local`, or DSR.

### Worked task

> *"Expose `portal` outside the cluster on a stable address. Backends must log the real client IP from a second, node-port entry point."*

1. Make the LoadBalancer Service with `Cluster` policy; create pool and announcement policy.
2. Add a second Service of type `NodePort` with `externalTrafficPolicy: Local`.
3. Verify from **outside** the cluster, and read the backend's log to see which address it saw.

Lab: `services/01-l4-services`

## kube-proxy and CNI alternatives

### What kube-proxy really is

Despite its name it proxies nothing. It is a **controller that writes kernel rules**. Traffic never passes through the kube-proxy process, which is why killing it does not break existing Services; it only stops updates.

### Four ways to do the same job

| Data plane | How a backend is found | With thousands of Services |
|---|---|---|
| iptables (Linux default) | walk chains of rules, random probability | rules are checked one by one for each new connection; slow updates |
| nftables (successor) | one lookup in a map | stays flat |
| IPVS (deprecated) | kernel load balancer, hash table | stays flat |
| eBPF (Cilium) | BPF map lookup, can happen at `connect()` | flat, fewer steps |

The eBPF socket hook deserves a sentence: for in-cluster clients Cilium can swap the destination **when the application calls `connect()`**, so no packet with the ClusterIP is ever created. `tcpdump` in the pod shows the backend address directly.

Cilium's view of the same kind of Service:

```console
$ cilium-dbg service list
ID  Frontend              Service Type  Backend
4   10.96.0.10:53/TCP     ClusterIP     1 => 10.244.1.191:53/TCP (active)
                                        2 => 10.244.1.240:53/TCP (active)
```

And `iptables-save -t nat | grep -c KUBE-SVC` on that node prints `0`. **Look in the right place for the data plane you have.**

### Checking and changing the mode

```sh
docker exec <node> curl -s localhost:10249/proxyMode      # on a real node: curl on the node
kubectl -n kube-system edit cm kube-proxy                 # set mode:
kubectl -n kube-system rollout restart ds/kube-proxy
```

### Replacing kube-proxy on a running cluster

Cilium must now do the whole job: ClusterIP, NodePort, LoadBalancer, affinity. There is a chicken-and-egg problem: Cilium normally reaches the API server through the `kubernetes` ClusterIP, which kube-proxy implements. So you must first give Cilium a direct address.

```sh
helm upgrade cilium cilium/cilium -n kube-system --reuse-values \
  --set kubeProxyReplacement=true --set k8sServiceHost=<api host> --set k8sServicePort=6443
kubectl -n kube-system delete ds kube-proxy
kubectl -n kube-system delete cm kube-proxy          # or kubeadm upgrade reinstalls it
iptables-save | grep -v KUBE | iptables-restore      # on every node
kubectl -n kube-system rollout restart ds/cilium deploy/cilium-operator
```

Order matters. Existing connections may break during the switch, so treat it as maintenance. Verify with `cilium-dbg status | grep KubeProxyReplacement`.

Labs: `services/02-kube-proxy`, `services/07-replace-kube-proxy`

## Customizing CoreDNS

### What it is

CoreDNS is an ordinary Deployment in `kube-system`, behind a Service named `kube-dns` (the name is historical). Its behaviour is one file, the **Corefile**: server blocks containing **plugins**.

### What happens to one lookup

The pod's resolver configuration drives it:

```
search book.svc.cluster.local svc.cluster.local cluster.local
nameserver 10.96.0.10
options ndots:5
```

`ndots:5` means: a name with fewer than five dots is tried with each search suffix **first**. So `shop` becomes `shop.book.svc.cluster.local` and hits at once. But `api.github.com` (two dots) is tried as `api.github.com.book.svc.cluster.local`, then two more, all answered "no such name", before the real query. A trailing dot (`api.github.com.`) skips the search list.

You can watch the search list at work: `nslookup shop` also reports `NXDOMAIN` for `shop.svc.cluster.local` and `shop.cluster.local`. Those are the suffixes that do not exist, not an error.

Inside CoreDNS:

1. The **server block** whose zone matches best is chosen.
2. Plugins run in a **fixed order built into CoreDNS**, not the order you write them.
3. Each either answers or passes the query on.

### The Corefile you will find

```
.:53 {
    errors                       # log errors
    health { lameduck 5s }       # liveness endpoint
    ready                        # readiness endpoint
    kubernetes cluster.local in-addr.arpa ip6.arpa {   # cluster names, from the API
       pods insecure
       fallthrough in-addr.arpa ip6.arpa
       ttl 30
    }
    prometheus :9153             # metrics
    forward . /etc/resolv.conf   # everything else -> the node's resolvers
    cache 30
    loop                         # crash on forwarding loops
    reload                       # pick up ConfigMap changes
    loadbalance                  # shuffle A records
}
```

### The changes that get asked for

```
.:53 {
    log                                                    # query logging
    rewrite name exact api.legacy.local api.ns.svc.cluster.local
    hosts {
        10.99.0.10 db.corp.test
        fallthrough        # without it every other name fails
    }
    ...
}
corp.example:53 {          # stub domain: its own server block
    forward . 10.0.0.53
}
```

`fallthrough` and the closing `}` must be on separate lines.

### Records Kubernetes creates

| Query | Answer |
|---|---|
| `svc.ns.svc.cluster.local` | the ClusterIP |
| same, headless Service | one A record per ready pod |
| `_http._tcp.svc.ns.svc.cluster.local` (SRV) | port number for a **named** port |

### Do it safely

```sh
kubectl get cm coredns -n kube-system -o yaml > coredns.bak
kubectl -n kube-system edit cm coredns
kubectl -n kube-system rollout restart deploy/coredns     # or wait for reload
kubectl -n kube-system logs deploy/coredns                # a syntax error shows here
```

A syntax error crash-loops CoreDNS and takes down name resolution for the whole cluster. Test immediately: a cluster name **and** an external name.

Lab: `services/03-coredns`

## Troubleshooting Service traffic

### The chain

```
name -> virtual IP rules -> endpoint list -> port mapping -> pod network -> application
CoreDNS   kube-proxy/eBPF    selector,         port vs         CNI, policy
                             readiness         targetPort
```

The symptom tells you where to start:

| Symptom | Start at |
|---|---|
| could not resolve host | DNS |
| immediate **connection refused** | no ready endpoints, wrong `targetPort`, app on localhost |
| **timeout** | policy, `internalTrafficPolicy` or `externalTrafficPolicy: Local` with no local pod |
| works by IP, not by name | DNS |

### A worked diagnosis

> *"`curl http://orders.shop` is refused."*

```sh
kubectl get svc orders -n shop -o wide              # note port, targetPort, selector
kubectl get endpointslice -n shop -l kubernetes.io/service-name=orders
```

- **No addresses:** compare the selector with `kubectl get pod --show-labels`, then check readiness (`kubectl get pod` shows `0/1`).
- **Addresses present:** `curl <podIP>:<targetPort>`. Refused there too: the port is wrong or the app listens on `127.0.0.1` (`ss -lnt` in the pod).
- **Pod IP works, Service does not:** the Service's `targetPort` differs from the port you just used.

Change one thing, retest, and only then look further.

Lab: `services/04-troubleshoot-services`

## Pod endpoint availability

### The race you must understand

When a pod is deleted, two things start **at the same time**:

```
            pod deleted
           /           \
 kubelet: preStop,      EndpointSlice controller: mark not ready
 then SIGTERM           -> every node updates its rules (takes a moment)
```

Nothing makes the left side wait for the right. If the process exits quickly, some node still sends new connections to a dead pod. A short `preStop` sleep keeps the process serving while the rules catch up.

```yaml
lifecycle:
  preStop:
    sleep: {seconds: 10}
```

### A rollout with no dropped requests

1. The new pod starts.
2. Only when its **readiness** probe passes does it enter the EndpointSlice.
3. Only then (`maxUnavailable: 0`) is an old pod removed.
4. The old pod's `preStop` sleep covers the propagation gap.

All three are needed: readiness, `maxUnavailable: 0`, `preStop`.

### Related settings

- **Readiness** controls traffic; **liveness** restarts containers. A liveness probe that checks a database can restart your whole fleet.
- EndpointSlice conditions: `ready`, `serving` (ready even while terminating), `terminating`.
- `PodDisruptionBudget` limits **voluntary** disruption such as a drain. It does nothing for rollouts or crashes.
- `spec.trafficDistribution: PreferSameZone` or `PreferSameNode` keeps traffic close, falling back when nothing is close.
- `publishNotReadyAddresses: true` for headless peer discovery (members must find each other before they are ready).

Lab: `services/05-endpoint-availability`

## Gateway API

### Why it replaced Ingress

Ingress had one object for everything, and every extra feature became a vendor annotation. Gateway API splits the job by **who owns what**:

```
GatewayClass   platform team     "which controller implements gateways"
   ^
Gateway        cluster operator  "listen here: ports, protocols, certificates, who may attach"
   ^  parentRefs
HTTPRoute      application team  "requests like this go to these Services"
   |  backendRefs
   v
Service -> pods
```

### What happens at runtime

1. A **controller** (Cilium operator, istiod) watches these objects.
2. For a `Gateway` it creates a data plane (usually Envoy) and a LoadBalancer Service for its address.
3. It turns routes into Envoy configuration and writes `status` back.
4. A request arrives. Envoy matches the **listener** (port, hostname or SNI), then the **route** (path, headers), applies filters, and picks a backend **pod** by weight.

Envoy is an L7 proxy: it **ends** the client connection and opens a **new** one to the pod. That is why it can route on HTTP, and why the backend sees the proxy's address (the client is in `X-Forwarded-For`).

On the cluster this looks like:

```console
$ kubectl get gatewayclass,gateway,httproute -A
NAME          CONTROLLER                     ACCEPTED
.../cilium    io.cilium/gateway-controller   True
NAMESPACE  NAME       CLASS   ADDRESS          PROGRAMMED
infra      .../main   cilium  172.22.255.200   True
NAMESPACE  NAME      HOSTNAMES
app        .../app   ["app.lab.test"]

$ kubectl get svc -n infra
cilium-gateway-main  LoadBalancer  10.96.39.49  172.22.255.200  80:32711/TCP
```

### Status is your debugger

| Where | Condition | False or odd means |
|---|---|---|
| Gateway | `Accepted`, `Programmed` | class or address problem |
| listener | `ResolvedRefs` | certificate Secret missing or not permitted |
| HTTPRoute `status.parents` | `Accepted` | `NotAllowedByListeners`, `NoMatchingListenerHostname` |
| HTTPRoute `status.parents` | `ResolvedRefs` | `BackendNotFound`, `RefNotPermitted` |

An HTTPRoute with **no** `status.parents` at all has no controller looking at it: wrong `parentRefs`.

### Crossing namespaces

| Reference | Permission needed |
|---|---|
| route attaches to a Gateway elsewhere | the listener's `allowedRoutes` |
| route points at a Service elsewhere, or Gateway at a Secret elsewhere | a `ReferenceGrant` **in the target's namespace** |

The logic: the owner of the thing being referred to must agree.

### Rules

- Conditions inside one `matches` entry are ANDed; separate entries are ORed. The most specific match wins.
- Filters: `RequestRedirect`, `URLRewrite`, `RequestHeaderModifier`, `ResponseHeaderModifier`, `RequestMirror`.
- Traffic split: `backendRefs[].weight`.

**The Gateway API website is not on the exam's allowed list** (a task may link it in Quick Reference). Be able to write a Gateway and HTTPRoute from memory (appendix B), and use `kubectl explain httproute.spec.rules`.

Lab: `services/06-gateway-httproute`

## Chapter summary

- A ClusterIP is a rule, not a host. Translation happens on the client's node, once per connection.
- `Cluster` versus `Local` trades even spread for the client's address.
- LoadBalancer needs both an address and a way to announce it.
- With eBPF, look in Cilium, not iptables.
- `ndots` and search domains shape every lookup.
- Readiness, `maxUnavailable: 0` and `preStop` together give clean rollouts.
- For Gateway API, read status before changing anything.

## Questions

1. Why does `ping` to a ClusterIP often fail?
2. A gRPC client sends all its requests to one of five pods. Why, and what fixes it?
3. An HTTPRoute has `ResolvedRefs: False, reason RefNotPermitted`. What do you create, and where?
4. You remove kube-proxy and new pods cannot reach the API server. What did you forget?
5. A rollout drops a few requests despite readiness probes. Explain.

**Answers.** 1. No interface owns it; only the listed ports are translated. 2. Balancing is per connection and HTTP/2 multiplexes on one; use an L7 proxy (Gateway or mesh) or client-side balancing over a headless Service. 3. A `ReferenceGrant` in the referred-to object's namespace. 4. `k8sServiceHost`/`Port` for Cilium. 5. Termination and endpoint removal race; add a `preStop` sleep.
