# 1. Core Infrastructure and CNI (15%)

**The problem.** A container runtime can start a process in a new network namespace, but that namespace is empty: a loopback interface and nothing else. Something has to give it an interface, an address and a way to the rest of the cluster, and take them back afterwards. Kubernetes does not do this itself. It states the rules and leaves the work to a plugin.

The rules (the Kubernetes network model):

- every pod has its own IP address;
- pods reach each other on those addresses, on any node, **without NAT**;
- agents on a node can reach the pods on that node.

How those rules are met is the CNI plugin's business. That is why two clusters can look identical through `kubectl` and completely different on the node.

## Installing and configuring CNI plugins

### The moving parts

CNI (Container Network Interface) is a very small contract. A "plugin" is an **executable file**. The runtime runs it with the action in an environment variable (`ADD`, `DEL`, `CHECK`) and a JSON configuration on standard input. The plugin does its work, prints JSON describing what it created, and exits.

| Component | Runs as | Job |
|---|---|---|
| kubelet | service on the node | decides a pod must run, asks the runtime for a sandbox |
| container runtime (containerd) | service on the node | creates the namespace, reads the CNI config, runs the plugin |
| CNI plugin binaries in `/opt/cni/bin` | short-lived processes | create the interface, assign the address, add routes |
| CNI config in `/etc/cni/net.d` | a file | says which plugins to run, in which order |
| CNI agent (`cilium-agent`, `calico-node`) | DaemonSet | installs binary and config, keeps routes, rules or eBPF programs up to date |
| CNI operator or controller | Deployment | cluster-wide jobs such as handing out address ranges |

Note the division: the **plugin** runs once when a pod is created; the **agent** runs for ever and handles everything that changes later (new nodes, new Services, new policies).

### What happens when a pod starts

```
 scheduler      kubelet           containerd                CNI plugin           CNI agent
    |  bind pod    |                   |                        |                    |
    |------------->|  RunPodSandbox    |                        |                    |
    |              |------------------>| create netns           |                    |
    |              |                   | ADD (JSON on stdin)    |                    |
    |              |                   |----------------------->| get IP (IPAM)      |
    |              |                   |                        | veth pair, routes  |
    |              |                   |                        |------------------->| new endpoint:
    |              |                   |<-----------------------|  result: IP        |  identity, policy,
    |              |<------------------|                        |                    |  forwarding
    |              | start app containers; status.podIP is set
```

This picture is a troubleshooting tool. A pod stuck in `ContainerCreating` with a `FailedCreatePodSandBox` event failed somewhere between `RunPodSandbox` and the result. A node that is `NotReady` with `container runtime network not ready` has no configuration for containerd to use at all.

### What it looks like on a node

A cluster with kind's simple CNI:

```console
$ ls /etc/cni/net.d
10-kindnet.conflist
$ ls /opt/cni/bin
host-local  loopback  portmap  ptp
```

```json
{
  "cniVersion": "0.3.1",
  "name": "kindnet",
  "plugins": [
    { "type": "ptp",
      "ipam": { "type": "host-local", "ranges": [[{ "subnet": "10.244.1.0/24" }]],
                "routes": [{ "dst": "0.0.0.0/0" }] },
      "mtu": 1500 },
    { "type": "portmap", "capabilities": { "portMappings": true } }
  ]
}
```

Read it as a recipe. It is a **chain**: run `ptp` (make a point-to-point veth link), which asks `host-local` for an address from this node's range and adds a default route; then run `portmap` (needed for `hostPort`). Each `type` is the name of a file in `/opt/cni/bin`.

With Cilium the whole chain collapses into one plugin, because the agent does the rest:

```json
{"cniVersion":"1.0.0","name":"cilium","plugins":[{"type":"cilium-cni"}]}
```

The runtime uses the **lexically first** file in the directory. A leftover `00-something.conflist` silently wins over `05-cilium.conflist`.

### How packets cross nodes

Pods on one node are easy: the node has a route to each. Between nodes there are two designs.

**Overlay (encapsulation).** The pod's packet is wrapped inside a UDP packet (VXLAN or Geneve) addressed from node to node.

```
 [ node A IP -> node B IP | UDP | VXLAN | pod A IP -> pod B IP | data ]
   what the network sees                  what the pods see
```

It works on any network, because the network only sees node addresses. The price is about 50 bytes of headers, so the pod MTU must be smaller.

**Native routing.** The pod packet travels as it is, so the network must know where each node's pod range lives: cloud routes, static routes, or BGP (chapter 3).

You can read the design from the node's routing table. Cilium in tunnel mode:

```console
10.244.0.0/24 via 10.244.1.101 dev cilium_host src 10.244.1.101 mtu 1450   <- remote node's pods: tunnel, smaller MTU
10.244.1.0/24 via 10.244.1.101 dev cilium_host src 10.244.1.101            <- this node's pods
172.22.0.0/16 dev eth0                                                     <- the node network
```

The simple CNI, using native routing:

```console
10.244.0.0/24 via 172.22.0.2 dev eth0          <- "that node's pods? hand them to that node"
10.244.1.6 dev veth912cbf2e scope host         <- one route per local pod, into its veth
```

### Installing and changing a CNI

- **Cilium:** `helm upgrade --install cilium cilium/cilium -n kube-system ...`. To change one setting on a running cluster: `--reuse-values --set key=value`, then `kubectl -n kube-system rollout restart ds/cilium`. The agents read their configuration at start; without the restart nothing changes.
- **Calico:** apply the operator, then an `Installation` resource describing IP pools and encapsulation.
- **Before installing,** find the cluster's pod range: `kubectl get nodes -o jsonpath='{.items[*].spec.podCIDR}'`, or `--cluster-cidr` in the controller-manager manifest. A CNI configured with another range gives pods addresses the rest of the cluster does not expect.
- **Health:** `kubectl -n kube-system exec ds/cilium -- cilium-dbg status --verbose`.

### Worked task

> *"The nodes of this new cluster are NotReady and CoreDNS is Pending. Install the CNI."*

1. `kubectl describe node` shows `container runtime network not ready: ... cni plugin not initialized`. That confirms it: no CNI, not a broken kubelet.
2. CoreDNS is Pending because it cannot schedule onto NotReady nodes. It needs no separate fix.
3. Read the pod CIDR before installing.
4. Install, then wait for the agent DaemonSet, then check nodes, then CoreDNS. Test with two pods on **different** nodes; same-node tests pass even when node-to-node networking is broken.

Lab: `core/01-install-cni`

## IPAM and pod CIDR allocation

### The problem

Thousands of pods, many nodes, every address unique, and no central question per pod. **IPAM** (IP Address Management) solves it by giving each node a slice in advance, or on demand, and letting the node hand out addresses locally.

```
cluster CIDR 10.244.0.0/16
   |-- node A: 10.244.0.0/24  ->  10.244.0.5, .6, .7 ...
   |-- node B: 10.244.1.0/24  ->  10.244.1.6, .7, .8 ...
   `-- node C: 10.244.2.0/24
service CIDR 10.96.0.0/16   (separate: virtual addresses, never on an interface)
```

### Three designs you should recognise

| IPAM | Who gives a node its range | Where to look |
|---|---|---|
| host-local / Kubernetes | controller-manager writes `node.spec.podCIDR` | `kubectl get node -o yaml` |
| Cilium cluster-pool (default) | the Cilium operator, from its own pool | `kubectl get ciliumnodes -o yaml` |
| Calico | IPPools, cut into **blocks** claimed as needed | `ippools`, `blockaffinities` |

The difference matters when you hunt for "why this address". In Cilium cluster-pool mode, `node.spec.podCIDR` may say one thing while `CiliumNode` says another, and **CiliumNode is what counts**:

```console
$ kubectl get ciliumnodes -o jsonpath='{range .items[*]}{.metadata.name} {.spec.ipam.podCIDRs}{"\n"}{end}'
ckne-control-plane ["10.244.0.0/24"]
ckne-worker ["10.244.1.0/24"]
```

Calico's blocks behave differently: the first pod on a node claims a block (recorded as a `BlockAffinity`); when it fills, the node claims another. Blocks are smaller than a `/24`, so fewer addresses are stranded, at the price of more routes.

### Arithmetic you may need

Addresses in a range = 2^(32 - prefix length). `/28` = 16, `/26` = 64, `/24` = 256. A `/16` cluster with `/24` per node supports 256 nodes of about 254 pods.

### What breaks

| Symptom | Likely cause |
|---|---|
| pods stuck `ContainerCreating`, event `failed to allocate` / `no addresses available` | the pool or the node's range is exhausted |
| some pods reachable, others never | ranges overlap with the node network or another cluster |
| new pool configured, old pods unchanged | addresses are assigned at creation; recreate the pods |

Pod CIDR, service CIDR and node network **must not overlap**. Cluster Mesh additionally needs different pod CIDRs in every cluster.

### Worked task

> *"Pods in namespace `tenant` must get addresses from 10.250.0.0/24."* (Calico)

1. Create an `IPPool` with that CIDR.
2. Choose how to select it: a namespace or pod annotation `cni.projectcalico.org/ipv4pools: '["tenant-pool"]'`, or the pool's `nodeSelector`.
3. **Recreate the pods.** An annotation does not renumber a running pod.
4. Verify with `kubectl get pod -o wide`.

Lab: `core/02-pod-ipam`

## Linux tools for packet-level issues

### The route a packet takes through a node

Tools make sense once you know which stage each one looks at.

```
 veth -> tc (eBPF) -> PREROUTING -> routing decision -> FORWARD -> POSTROUTING -> tc (eBPF) -> NIC
            |          raw, mangle, nat (DNAT)  |       filter       nat (SNAT)
       Cilium acts here                         `-> INPUT -> local socket
```

| Question | Tool |
|---|---|
| Where would this packet be sent? | `ip route get <dst>` (with `from <src> iif <veth>` for forwarded traffic) |
| Which interfaces and addresses exist? | `ip -br addr`, `ip -br link`, `ip -d link show <if>` |
| Is something rewriting or dropping it? | `iptables-save`, `iptables -vnL` (counters), `nft list ruleset` |
| Which connections does the kernel remember? | `conntrack -L` |
| Did the packet pass this point? | `tcpdump -i <if> -nn` |
| Is anything listening? | `ss -lntp` inside the pod's namespace |

### Finding where a packet dies

Do not guess the cause; **locate the point**. A TCP connection starts with a SYN and expects a SYN-ACK. Capture at successive places until it is missing:

```
 client pod eth0 -> node veth -> node eth0 ~~~ node eth0 -> node veth -> server pod eth0
       (1)             (2)          (3)            (4)          (5)            (6)
```

- Seen at (2) but not (3): this node's routing or firewall.
- Seen at (3) but not (4): the network between, such as a blocked tunnel port.
- Seen at (6) with no SYN-ACK: nothing listening, or listening only on `127.0.0.1`.
- SYN-ACK leaves but never arrives: the **return** path; check routes and reverse-path filtering.

### Commands

```sh
ip -br a; ip route; ip route get <dst>          # watch for blackhole / unreachable
ip rule                                         # policy routing (Cilium uses fwmark rules)
ip link show type veth                          # pod interfaces on the node
iptables -vnL FORWARD                           # non-zero DROP counters are the clue
iptables-save -t nat | grep <service-ip>        # kube-proxy, iptables mode
nft list table ip kube-proxy                    # kube-proxy, nftables mode
tcpdump -i any -nn host <podIP> and port 80
tcpdump -i eth0 -nn udp port 8472               # Cilium VXLAN (standard VXLAN: 4789)
nsenter -t <pid> -n ss -lntp                    # crictl inspect gives the pid
```

Tip: `iptables -Z` to zero counters, reproduce once, read them again.

**eBPF changes the picture.** Cilium handles packets at `tc`, before most netfilter hooks, so `iptables` may show nothing at all about them. Use `hubble observe --verdict DROPPED` and `cilium-dbg monitor --type drop`, which report the reason.

**The MTU trap.** Small requests work, large responses hang. A tunnel reduced the usable size. Test with `ping -M do -s 1400 <ip>`, lowering the size until it passes.

Lab: `core/03-linux-tools`

## Troubleshooting pod connectivity

### One request, step by step

Here is the client pod from our example. Everything it needs is in two commands:

```console
$ ip route
default via 10.244.1.1 dev eth0
10.244.1.0/24 via 10.244.1.1 dev eth0

$ cat /etc/resolv.conf
search book.svc.cluster.local svc.cluster.local cluster.local
nameserver 10.96.0.10
options ndots:5
```

Every packet goes to the node (the default route), and names are resolved by the `kube-dns` Service. Then `curl http://shop`:

1. The resolver appends the search domains, because `shop` has fewer than 5 dots.
2. The query goes to `10.96.0.10`, a Service address, and is translated to a CoreDNS pod.
3. CoreDNS answers with `shop`'s ClusterIP.
4. The application connects; the node translates the ClusterIP to a ready pod.
5. The CNI carries the packet to that pod.
6. Policy is checked at both ends.
7. The application must be listening on the pod IP.

### Peel the layers in order

Each test removes one layer. The **first failure names the layer**.

| Test | If it fails, look at |
|---|---|
| 1. pod IP, same node | application listen address, NetworkPolicy, agent on that node |
| 2. pod IP, other node | tunnel port, routes, MTU, encryption peers |
| 3. Service ClusterIP | selector, endpoints, `targetPort`, kube-proxy or its replacement |
| 4. Service name | `dnsPolicy`, `/etc/resolv.conf`, CoreDNS pods and endpoints |

Details that catch people:

- `dnsPolicy: Default` means **the node's** resolver, not cluster DNS. The usual value is `ClusterFirst`; a pod using `hostNetwork` needs `ClusterFirstWithHostNet`.
- `kubectl get endpointslice -n kube-system -l kubernetes.io/service-name=kube-dns` must list addresses.
- A pod without tools: `kubectl debug -it <pod> --image=nicolaka/netshoot --target=<container>` shares its network namespace.
- Refused versus timeout: **refused** means a reply came back saying no; **timeout** means silence (drop or black hole).

Lab: `core/04-pod-connectivity`

## Multi-interface pods

### Why

A normal pod has one interface. Some workloads need a second, separate network: a storage network, a telco function with separate control and user planes, or a low-latency path around the cluster network. Kubernetes has no field for this, so a **meta-plugin** does it.

### The parts

- **Multus** writes a config that sorts first, so the runtime calls it instead of the cluster CNI.
- **Delegate plugins** do the real work: the cluster CNI for `eth0`; `bridge`, `macvlan`, `ipvlan` or `sriov` for extra interfaces.
- **NetworkAttachmentDefinition**: a custom resource holding one extra network's CNI config.
- **IPAM for that network**: `host-local`, `static` or `whereabouts`.

### At runtime

```
containerd --ADD--> Multus --ADD--> cluster CNI            -> eth0  (known to Kubernetes)
                      |
                      |  reads annotation k8s.v1.cni.cncf.io/networks: data-net
                      |  fetches NetworkAttachmentDefinition "data-net"
                      `-ADD--> bridge/macvlan plugin        -> net1  (unknown to Kubernetes)
```

Multus records what it did in the pod's `k8s.v1.cni.cncf.io/network-status` annotation. Read it first when an interface is missing.

The most important consequence: **Kubernetes knows only about `eth0`**. Services, endpoints, readiness probes and NetworkPolicy ignore `net1`.

### Configuring it

```yaml
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata: {name: data-net}
spec:
  config: '{"cniVersion":"1.0.0","type":"bridge","bridge":"br-data",
            "ipam":{"type":"host-local","subnet":"192.168.50.0/24"}}'
```

Attach with the pod annotation `k8s.v1.cni.cncf.io/networks: data-net` (or `namespace/name@interface`). The annotation is read at pod creation.

| Symptom | Cause |
|---|---|
| pod stuck, `failed to find plugin "macvlan"` | the binary is not in `/opt/cni/bin` on that node |
| pods on different nodes cannot reach each other on `net1` | a `bridge` is local to one node; use macvlan or ipvlan on a real network |
| two nodes hand out the same address | `host-local` is per node; use `whereabouts` for cluster-wide |

Lab: `core/05-multus`

## Chapter summary

- CNI is executables plus a config file; agents do the ongoing work.
- The runtime, not the kubelet, runs the plugin; the lexically first config wins.
- Overlay wraps pod packets; native routing needs the network to know pod ranges.
- IPAM gives nodes slices; check the resource your IPAM actually uses.
- Troubleshoot by locating: pod IP, cross-node, Service IP, name.
- Multus adds interfaces that Kubernetes itself does not see.

## Questions

1. A node is `Ready` but new pods stay in `ContainerCreating`. Which log do you read, and why that one?
2. Cross-node traffic fails only for large responses. What do you suspect and how do you prove it?
3. You add a Calico pool and annotate a namespace. Existing pods keep their old addresses. Bug?
4. Why can a pod on a Multus network not be reached through a Service on its `net1` address?
5. `tcpdump` sees the SYN arrive at the server pod and no SYN-ACK. Name two causes.

**Answers.** 1. The runtime's (`journalctl -u containerd`) and the pod's events: the runtime runs the plugin and reports its error. 2. MTU reduced by a tunnel or encryption; `ping -M do -s <size>`. 3. No: addresses are assigned at creation. 4. EndpointSlices carry only the primary pod IP. 5. Nothing listening on that port, or listening only on `127.0.0.1`.
