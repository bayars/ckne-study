# 3. Advanced Traffic Management (20%)

The first two chapters covered traffic the cluster handles by default. This one covers four cases where the default is not good enough:

| Default behaviour | Why it is not enough | Tool |
|---|---|---|
| any replica will do | LLM replicas differ widely | Inference Extension |
| pod addresses mean nothing outside | the network must reach them | L2 announcements, BGP |
| outgoing traffic wears the node's address | firewalls need a stable source | egress gateway |
| a cluster ends at its edge | services span clusters | Cluster Mesh, MCS |

## LLM traffic (Gateway API Inference Extension)

### Why ordinary load balancing fails

A web request takes milliseconds and costs about the same on every replica. A request to a language model can run for a minute, costs vary by a hundred times with prompt and output length, and replicas are **not** interchangeable:

- one has a queue of forty requests, another is idle;
- one has its **KV cache** (the model's working memory of processed tokens) nearly full;
- one already holds the beginning of this prompt and can skip recomputing it;
- only some have the LoRA adapter (a small fine-tuned add-on) being asked for.

Round robin sees none of this.

### The parts

| Component | Job |
|---|---|
| Gateway (Envoy) | receives the request |
| HTTPRoute | points at an **InferencePool** instead of a Service |
| InferencePool | which pods form the pool, on which port, and who picks |
| Endpoint Picker (EPP) | scores the pods and chooses one |
| model servers (vLLM) | publish metrics: queue length, cache use, adapters |

### One request

```
client --POST /v1/completions--> Envoy gateway
                                   |  route -> InferencePool
                                   |  "which pod?"  (ext-proc, a gRPC stream)
                                   v
                              Endpoint Picker  <--scrapes metrics-- model pod 1
                                   |                              model pod 2
                                   |  "use 10.244.1.7:8000"       model pod 3
                                   v
                                 Envoy ------- forwards to that pod, streams tokens back
```

**ext-proc** (external processing) lets Envoy pause a request and ask another service what to do with it. The picker has been collecting metrics all along, so the answer is immediate. Envoy then sends the request **straight to the chosen pod**, bypassing Service load balancing.

### How the picker decides

The EPP configuration lists **plugins** and a **scheduling profile** that says which to use and how much each weighs:

| Scorer | Prefers the replica with |
|---|---|
| `queue-scorer` | the fewest waiting requests |
| `kv-cache-utilization-scorer` | the most free cache |
| `prefix-cache-scorer` | this prompt's beginning already cached |
| `lora-affinity-scorer` | the requested adapter already loaded |

```yaml
apiVersion: inference.networking.x-k8s.io/v1alpha1
kind: EndpointPickerConfig
plugins:
- type: queue-scorer
- type: kv-cache-utilization-scorer
- type: prefix-cache-scorer
schedulingProfiles:
- name: default
  plugins:
  - {pluginRef: queue-scorer, weight: 2}
  - {pluginRef: kv-cache-utilization-scorer, weight: 2}
  - {pluginRef: prefix-cache-scorer, weight: 3}
```

Each scorer rates every pod; the weighted sum wins. A plugin that is declared but **not referenced in a profile does nothing**.

### The resources

```yaml
apiVersion: inference.networking.k8s.io/v1
kind: InferencePool
metadata: {name: models}
spec:
  selector: {matchLabels: {app: model-server}}
  targetPorts: [{number: 8000}]
  endpointPickerRef: {name: epp, port: {number: 9002}}
---
# in the HTTPRoute
backendRefs:
- {group: inference.networking.k8s.io, kind: InferencePool, name: models}
```

`InferenceObjective` adds request priority. The gateway implementation must support the extension and have it switched on (Istio: `ENABLE_GATEWAY_API_INFERENCE_EXTENSION=true` on istiod). Set a long `timeouts.request`: generations stream for a long time.

### Debugging

1. HTTPRoute `ResolvedRefs`: is the pool found?
2. Pool status and selector: are pods selected and ready?
3. EPP logs: is it scraping, what does it choose?
4. Call a model pod directly: is the server itself fine?

The labs use a **simulator** instead of a real model, so no GPU is needed. It adds a response header `x-inference-pod` showing who served you. Real model servers do not; use EPP logs there.

Labs: `advanced/01-llm-routing`, `advanced/05-llm-load-aware`

## Routing that exposes cluster networks

### The problem

A pod address, or a LoadBalancer address from your own pool, is meaningless to the network around the cluster. Some router must learn: "to reach that, send it to these nodes."

### Option 1: L2 announcements

One node is elected to answer **ARP** ("who has 192.0.2.50?") for the service address.

```
client on same subnet: "who has .50?"  ->  node B: "I do"  ->  all traffic enters at node B
```

Simple, needs no router configuration. But it works only **within one subnet**, one node carries all the traffic, and failover means another node taking over the address.

### Option 2: BGP

**BGP** (Border Gateway Protocol) is how routers tell each other which address ranges they can reach. The nodes become routing peers of your router.

```
     node A (AS 65001) ---.                     router learns:
                           >--- TCP 179 --- router (AS 65000)    10.244.0.0/24  via node A
     node B (AS 65001) ---'                                      10.244.1.0/24  via node B
                                                                 LB-IP/32       via A and B
```

1. Each selected node's Cilium agent opens a TCP 179 session to the router.
2. They compare **AS numbers** (autonomous system: the identity of a routing domain). The session becomes `Established`.
3. The agent **advertises** its pod CIDR and/or Service addresses, with itself as next hop.
4. The router installs the routes. With the same `/32` from several nodes it can spread load (**ECMP**, equal-cost multi-path).
5. A node dies: its session drops and its routes are withdrawn.

BGP only tells the network **where** things are. It carries no traffic itself.

From a lab cluster peered with an FRR router:

```console
$ cilium bgp peers
Node                 Local AS  Peer AS  Peer Address  Session State  Family        Received  Advertised
ckne-control-plane   65001     65000    172.22.0.8    established    ipv4/unicast  3         2
ckne-worker          65001     65000    172.22.0.8    established    ipv4/unicast  3         2

$ cilium bgp routes advertised ipv4 unicast peer 172.22.0.8
Node          VRouter  Peer        Prefix              NextHop
ckne-worker   65001    172.22.0.8  10.244.1.0/24       172.22.0.2
              65001    172.22.0.8  172.22.255.200/32   172.22.0.2
```

Each node advertises its own pod range; **both** advertise the same service address.

### Three resources, chained by reference

```
CiliumBGPClusterConfig     which nodes, local ASN, peers   --peerConfigRef-->
CiliumBGPPeerConfig        address families; selects       --matchLabels--->
CiliumBGPAdvertisement     what to announce (PodCIDR, Service addresses)
```

| Symptom | Cause |
|---|---|
| session stuck `active` | wrong peer address or ASN, TCP 179 blocked |
| `established`, nothing advertised | the peer config's `advertisements.matchLabels` selects no advertisement |
| pod CIDR advertised, Service not | the advertisement's `selector` does not match the Service |

The `cilium-dbg bgp` commands still exist but are deprecated; use `cilium bgp`.

Lab: `advanced/02-bgp-routes`

## Egress gateways

### The problem

A pod leaving the cluster is masqueraded (SNAT) to **its node's** address. Pods move between nodes, so an external firewall cannot allow-list them: it would have to allow every node, and everything on every node.

### What happens

```
 pod (node A) --tunnel--> gateway node G --SNAT to egress IP--> external service
                                                                sees only the egress IP
 reply <--tunnel-- node G <--------------------------------------'
```

1. A policy selects **pods** and **destination ranges** and names a gateway node.
2. A matching packet is not sent out by node A. eBPF tunnels it to the gateway node.
3. The gateway node translates the source to the chosen egress address.
4. The reply comes back to that address, is un-translated from conntrack and tunnelled home.

Consequences: the gateway node carries all that traffic (size it, and think about its failure), and this is **routing, not permission**: network policy still decides what is allowed.

### Configuring it (Cilium)

Prerequisites: `egressGateway.enabled=true`, `bpf.masquerade=true`, kube-proxy replacement.

```yaml
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata: {name: out}                       # cluster-scoped
spec:
  selectors:
  - podSelector: {matchLabels: {io.kubernetes.pod.namespace: partner, app: client}}
  destinationCIDRs: ["192.0.2.0/24"]
  egressGateway:
    nodeSelector: {matchLabels: {egress: "true"}}
    interface: eth0                          # or egressIP
```

Check with `cilium-dbg bpf egress list` on the gateway node, and prove it at the far end: the external server's log shows which address arrived.

Istio's equivalent is a `ServiceEntry` plus an egress Gateway.

Lab: `advanced/03-egress-gateway`

## Cross-cluster discovery and load balancing

### The problem

Run one service in two clusters, call it by one name, survive the loss of either.

### Cilium Cluster Mesh

```
  cluster west                                      cluster east
  clustermesh-apiserver  <---- mutual TLS ---->  clustermesh-apiserver
    (publishes services,                            (same)
     endpoints, identities)
    KVStoreMesh caches the other side
  agents read it and merge remote backends into their maps
```

1. A Service annotated as **global** exists in both clusters with the same name and namespace.
2. Each agent merges local and remote endpoints into one backend list.
3. DNS does not change: the name still resolves to the **local** ClusterIP.
4. At connect time eBPF may choose a remote pod. The packet goes node to node.
5. If local pods disappear, only remote backends remain and traffic continues.

Because packets are addressed to remote **pod** addresses, pod ranges must not overlap.

### Requirements

- unique `cluster.name` and `cluster.id`
- non-overlapping pod CIDRs
- a shared certificate authority
- node-to-node reachability and the same datapath mode

```sh
cilium clustermesh enable --context west        # and east
cilium clustermesh connect --context west --destination-context east
cilium clustermesh status --wait --context west
```

### Controlling the sharing

| Annotation on the Service | Effect |
|---|---|
| `service.cilium.io/global: "true"` | merge backends across clusters |
| `service.cilium.io/shared: "false"` | use remote backends, do not offer my own |
| `service.cilium.io/affinity: local` or `remote` | prefer one side, fall back to the other |

Policies can select by cluster with the label `io.cilium.k8s.policy.cluster`.

### The standard API

The Kubernetes **Multi-Cluster Services** API reaches a similar result: `ServiceExport` in the offering cluster creates a `ServiceImport` elsewhere, resolved as `svc.ns.svc.clusterset.local`. Istio has its own multicluster installation.

Lab: `advanced/04-cluster-mesh`

## Chapter summary

- LLM routing replaces round robin with a picker that reads each replica's state.
- L2 announcement is one node on one subnet; BGP is routed and can spread load.
- Egress gateways give a stable source address and become part of the data path.
- Cluster Mesh merges backends; DNS stays local; pod ranges must differ.

## Questions

1. The gateway works but every LLM request lands on the same busy pod. Where do you look first?
2. BGP is `established` but the router has no route to your LoadBalancer address. Two causes.
3. After adding an egress gateway policy, traffic to the partner is dropped. Is the policy an allow rule?
4. Two clusters are connected but a global Service only uses local pods. What do you check?

**Answers.** 1. The EPP configuration: which scorers the profile references; then EPP logs. 2. The advertisement's Service selector does not match; the peer config does not select the advertisement. 3. No: it only routes. Check network policy, then the gateway node and its `bpf egress list`. 4. Same name and namespace in both, the `global` annotation in both, `cilium clustermesh status`, and ready endpoints remotely.
