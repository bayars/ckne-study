# Introduction: how to think about cluster networking

> Unofficial study material, not affiliated with or endorsed by the CNCF or The Linux Foundation. It is written from public documentation and the public curriculum and contains no exam questions.
>
> Copyright 2026 Safa Bayar, licensed CC BY 4.0: https://creativecommons.org/licenses/by/4.0/

## Who this book is for

You have passed CKA and CKS. You can create a Deployment, expose it and write a NetworkPolicy. CKNE asks a different question: when traffic does **not** flow, or must flow in a particular way, do you know which component is responsible and how to change its behaviour?

So this book spends little time on how to create objects and most of it on **what happens after you create them**: which program notices, what it writes into the node, and what a packet meets on its way.

## The exam in one page

| Item | Detail |
|---|---|
| Format | performance based, 15 to 20 tasks, 2 hours |
| Pass mark | 67% |
| Kubernetes version | 1.37 |
| Documentation | kubernetes.io (docs and blog), docs.cilium.io, istio.io/latest/docs, plus links a task offers in its Quick Reference box |

| Domain | Weight | Chapter |
|---|---|---|
| Core infrastructure and CNI | 15% | 1 |
| Service networking and DNS | 25% | 2 |
| Advanced traffic management | 20% | 3 |
| Network security and policy | 25% | 4 |
| Observability | 15% | 5 |

Six minutes per task on average. Knowing where to look matters less than knowing **what to look for**.

## The one idea behind everything

Kubernetes moves no packets. It is a database of intentions with many programs watching it. Each watcher turns part of that database into something real on a node or in a proxy.

```
                     you write objects
                            |
                            v
                   +------------------+
                   |    API server    |   Pods, Services, EndpointSlices,
                   |      (etcd)      |   NetworkPolicies, Gateways, routes
                   +------------------+
          watches |     |        |          | watches
         +--------+     |        |          +-----------+
         v              v        v                      v
      kubelet      CNI agent   kube-proxy         Gateway controller
         |              |        |  (or eBPF)           |
   starts sandbox   routes,    Service rules       configures Envoy
   calls CNI        policy     in the kernel       proxies
```

Three consequences follow, and they solve a surprising number of exam tasks.

1. **An object with no watcher does nothing.** A NetworkPolicy in a cluster whose CNI does not enforce policy is accepted and ignored. A Gateway whose class has no controller stays without an address for ever. An Ingress, an InferencePool or a NetworkAttachmentDefinition is just data until something reads it.
2. **When behaviour does not match the object, ask what the watcher did.** Read the object's `status`, then the watcher's logs, then the state it was supposed to create on the node.
3. **Fixing means changing the intention or repairing the watcher**, not editing the node by hand. A rule you add with `iptables` is overwritten at the next resync.

## Control plane, data plane

The **control plane** decides; the **data plane** carries packets. The API server, operators and istiod are control plane. The Linux kernel, eBPF programs, ztunnel and Envoy are data plane.

This split explains a failure pattern you will meet: if a controller is down, existing traffic **keeps flowing** with the last configuration it was given, but nothing new takes effect. "My change does nothing, everything else works" points at the control plane.

## The path of one request

Follow `curl http://shop` from a pod. Every chapter zooms into one or more of these steps.

```
 [1] app asks the resolver for "shop"
 [2] DNS query -> CoreDNS -> answer: the Service's ClusterIP          chapter 2
 [3] app connects to ClusterIP:80
 [4] node translates ClusterIP to one ready pod IP                    chapter 2
 [5] policy check as the packet leaves the client pod                 chapter 4
 [6] same node: straight to the pod's veth
     other node: tunnel or route across the network                   chapter 1
     (optionally encrypted, optionally through a proxy)          chapters 3, 4
 [7] policy check as it enters the server pod                         chapter 4
 [8] application accepts, replies; the node reverses the translation
 [*] at every step something can be observed                          chapter 5
```

Keep this list beside you. Troubleshooting is finding **the first step that does not happen**.

## Five minutes of Linux you will lean on

| Term | What it is | Why it matters here |
|---|---|---|
| network namespace | a private copy of interfaces, routes and firewall rules | each pod has one |
| veth pair | two virtual interfaces joined like a cable | one end is the pod's `eth0`, the other stays on the node |
| routing table | "for this destination, send that way" | decides local pod, remote node or gateway |
| netfilter | hooks in the kernel where rules can accept, drop or rewrite | iptables and nftables program it |
| conntrack | the kernel's memory of connections | makes address translation work for replies |
| eBPF | small verified programs attached to kernel hooks | how Cilium does routing, Services and policy |
| MTU | largest packet a link carries | tunnels and encryption shrink what is left for you |

## How to use this book

Each chapter follows the same order: the problem, the moving parts, what happens at runtime (usually with output captured from the lab clusters), how it breaks, and an exam-style task worked through. Each ends with questions; answers follow them.

1. Read a section.
2. Run its lab (`./lab.sh up <lab>`, read the task, solve, `./lab.sh check <lab>`).
3. Come back and reread the runtime part. It reads differently once you have seen it.
4. Next day, redo the lab without the book.

Outputs in the text come from real clusters built by the labs. Your names, addresses and IDs will differ; the shapes will not.

Appendices: A, troubleshooting playbook; B, YAML to write from memory; C, self-test; D, deep dive on ztunnel and tracing.
