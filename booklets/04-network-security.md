# 4. Network Security and Policy (25%)

By default every pod can talk to every pod, in clear text, and nothing proves who is calling. Securing this is three separate jobs, and mixing them up is the most common mistake:

| Question | Mechanism |
|---|---|
| **May** A talk to B? | network policy |
| Can someone on the wire **read** it? | encryption: WireGuard, IPsec, TLS |
| **Who** is calling, and may they do **this**? | authentication (mTLS) and authorization |

A network can be encrypted and wide open, or tightly filtered and in clear text.

## Network policies

### What it is

A firewall expressed in **labels** instead of addresses, because addresses change and labels do not. The object does nothing by itself: the CNI agent enforces it.

### Identities

Cilium does not filter on IP addresses. Every distinct set of security-relevant pod labels gets a number, an **identity**. Both server pods here share one; the client has another:

```console
$ cilium-dbg endpoint list
ENDPOINT  POLICY (ingress)  POLICY (egress)  IDENTITY  LABELS              IPv4
91        Enabled           Disabled         60554     k8s:app=shop        10.244.1.92
1423      Enabled           Disabled         60554     k8s:app=shop        10.244.1.174
662       Disabled          Disabled         16350     k8s:app=client      10.244.1.118
```

A policy says "identity 16350 may reach 60554 on port 80". Scaling up adds pods, not rules. And the two `POLICY` columns tell you at once which pods are restricted in which direction.

### What happens to a packet

```
 client pod --[egress check]--> network --[ingress check]--> server pod
```

- A pod that **no** policy selects, in a direction, allows everything in that direction.
- Once **any** policy selects it, everything not allowed is denied. Policies only add allowances; their order does not matter.
- Replies to an allowed connection are allowed.
- A connection needs **both** the client's egress and the server's ingress to permit it.

A drop is silent. The client sees a **timeout**:

```console
$ curl -m3 http://shop
command terminated with exit code 28
$ hubble observe -n book --verdict DROPPED
book/client:53840 (ID:16350) <> book/shop-...:80 (ID:60554) policy-verdict:none INGRESS DENIED (TCP Flags: SYN)
```

Read it: who, to whom, both identities, **INGRESS** (so the server side refused), and that it died on the first SYN. `policy-verdict:none` means no rule allowed it.

### The traps in the YAML

```yaml
ingress:
- from:
  - namespaceSelector: {matchLabels: {kubernetes.io/metadata.name: web}}
    podSelector: {matchLabels: {app: front}}       # same list item: AND
# versus
  - from:
    - namespaceSelector: {...}
    - podSelector: {...}                           # two items: OR
```

- Egress policies forget DNS. Allow **UDP and TCP 53** to CoreDNS.
- Ports are the pod's `targetPort`, not the Service port.

### HTTP rules

An L4 rule sees ports. To see methods and paths the packet must be **parsed**, so Cilium redirects that port to an Envoy proxy on the node:

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: shop-get-only}
spec:
  endpointSelector: {matchLabels: {app: shop}}
  ingress:
  - fromEndpoints: [{matchLabels: {app: client}}]
    toPorts: [{ports: [{port: "80", protocol: TCP}], rules: {http: [{method: GET}]}}]
```

```console
$ curl -i http://shop            ->  HTTP/1.1 200 OK
$ curl -i -X POST http://shop    ->  HTTP/1.1 403 Forbidden
                                     Access denied

$ hubble observe -n book --protocol http
book/client -> book/shop:80  http-request  FORWARDED (GET http://shop/)
book/client -> book/shop:80  http-request  DROPPED   (POST http://shop/)
book/client <- book/shop:80  http-response FORWARDED (403 POST http://shop/)
```

Note the difference in symptom: an L4 denial **times out**, an L7 denial **answers 403**. That alone tells you which kind of rule stopped you.

### Domain names

Policy works on addresses, and external names resolve to addresses that change. Cilium learns them by watching DNS:

```
pod --DNS query--> [Cilium DNS proxy] --> CoreDNS
                    records: api.example.com = 198.51.100.7
pod --TCP 198.51.100.7:443--> allowed, because of that record
```

So `toFQDNs` **needs** a DNS rule with `rules.dns`. Without it Cilium never learns any address and everything is denied:

```yaml
egress:
- toEndpoints: [{matchLabels: {k8s:io.kubernetes.pod.namespace: kube-system, k8s-app: kube-dns}}]
  toPorts: [{ports: [{port: "53", protocol: ANY}], rules: {dns: [{matchPattern: "*"}]}}]
- toFQDNs: [{matchName: api.example.com}]
  toPorts: [{ports: [{port: "443", protocol: TCP}]}]
```

### Beyond NetworkPolicy

| Need | Field |
|---|---|
| explicit deny, beats any allow | `ingressDeny`, `egressDeny` |
| add rules without switching on default deny | `enableDefaultDeny: {ingress: false, egress: false}` |
| outside the cluster | `toEntities: [world]`, `toCIDR`, `toCIDRSet` |
| whole cluster | `CiliumClusterwideNetworkPolicy` |

### Method for a "fix the policy" task

1. Reproduce, and note whether it times out or answers 403.
2. `hubble observe --verdict DROPPED` for direction and identities.
3. List **all** policies selecting either pod (`kubectl get netpol,cnp,ccnp -A`).
4. Change the narrowest thing. Then test that allowed traffic works **and** forbidden traffic still fails.

Labs: `security/01-netpol-broken`, `02-cilium-l7`, `03-egress-fqdn`

## Node and pod level encryption

### What it protects

Policy controls who may connect; the bytes still cross the network readable. **Transparent encryption** encrypts traffic between nodes, with no change to applications.

### WireGuard at runtime

```
 pod A -> [node A: cilium_wg0 encrypts] == UDP 51871 == [node B: cilium_wg0 decrypts] -> pod B
          the wire shows only node A -> node B, ciphertext
```

1. Each agent creates an interface `cilium_wg0` and a key pair.
2. It publishes the public key on its `CiliumNode`:

```console
$ kubectl get ciliumnodes -o jsonpath='{.items[*].metadata.annotations}'
{"network.cilium.io/wg-pub-key":"wXlW...UY="} {"network.cilium.io/wg-pub-key":"HXQg...zY="}
```

3. Every node adds every other as a peer with that node's pod addresses. No key distribution for you to do.
4. Packets to a remote pod are steered into the interface.

```console
$ cilium-dbg encrypt status
Encryption: Wireguard
Interface: cilium_wg0
	Number of peers: 1
$ ip link show cilium_wg0
cilium_wg0: <POINTOPOINT,NOARP,UP> mtu 1405 ... wireguard
```

Notice the **MTU 1405**: encryption takes room in every packet.

What it does **not** do: traffic between two pods on the same node never leaves it and is not encrypted; and it proves which **node** sent something, not which workload.

### WireGuard or IPsec

| | WireGuard | IPsec |
|---|---|---|
| keys | generated per node, automatic | a Secret `cilium-ipsec-keys` you create and rotate |
| node-to-node | `encryption.nodeEncryption=true` | not available with that flag |
| on the wire | UDP 51871 | ESP |
| choose when | by default | a required cipher or compliance rule |

```sh
helm upgrade cilium cilium/cilium -n kube-system --reuse-values \
  --set encryption.enabled=true --set encryption.type=wireguard --set encryption.nodeEncryption=true
kubectl -n kube-system rollout restart ds/cilium
```

With node encryption, control-plane nodes opt out by default.

**Prove it, do not assume it:** `tcpdump -i eth0 -nn` should show UDP 51871 between nodes and no readable HTTP.

Lab: `security/04-encryption-wireguard`

## TLS certificates for Gateway API

### What TLS gives a client

Encryption, and proof that the server owns the name: a certificate signed by an authority the client already trusts.

### The chain of objects

```
Issuer  --signs-->  Certificate  --cert-manager writes-->  Secret (tls.crt, tls.key)
                                                              ^ certificateRefs
                                                        Gateway listener (port 443)
```

| Object | Means |
|---|---|
| `Issuer` / `ClusterIssuer` | **how** to sign: self-signed, your CA, ACME |
| `Certificate` | **what** you want: names, lifetime, target Secret |
| `CertificateRequest` | the individual signing attempt; look here when stuck |
| Secret | the result |

To build your own CA: a self-signed `Issuer`, then a `Certificate` with `isCA: true`, then an `Issuer` of type `ca` using that Secret.

```console
$ kubectl get issuer,certificate,certificaterequest -A
certs  issuer/selfsigned                True
certs  issuer/lab-ca                    True
certs  certificate/lab-ca    True   lab-ca
certs  certificate/shop      True   shop-tls
certs  certificaterequest/shop-2     Approved=True  Ready=True  lab-ca
```

### At runtime

1. cert-manager generates the key, creates the request, has it signed, writes the Secret.
2. The gateway controller reads the Secret into Envoy (needing a `ReferenceGrant` if the Secret is in another namespace).
3. A client connects and names the host it wants (**SNI**, sent in the clear at the start of the handshake). Envoy picks listener and certificate by it.
4. The client checks the signature chain and that the name is in the certificate's **SAN** list.
5. Envoy decrypts, routes on HTTP, and forwards to the pod, in clear text unless a `BackendTLSPolicy` says otherwise.
6. Before expiry cert-manager renews the Secret and Envoy reloads it.

### Modes

| `tls.mode` | Who decrypts | Route type |
|---|---|---|
| `Terminate` | the gateway | HTTPRoute |
| `Passthrough` | the backend (gateway routes on SNI only) | TLSRoute |

### Checking

```sh
kubectl get certificate,certificaterequest -A
kubectl get gateway -n NS -o yaml            # listener ResolvedRefs
openssl s_client -connect IP:443 -servername shop.lab.test </dev/null \
  | openssl x509 -noout -issuer -ext subjectAltName
curl --cacert ca.crt --resolve shop.lab.test:443:IP https://shop.lab.test/
```

Do not settle for `curl -k`: it hides exactly the errors you are looking for.

Lab: `security/05-gateway-tls`

## Pod-level authentication and authorization

### Why addresses are not identity

A policy built on addresses or labels trusts the network to report them honestly, and says nothing about **which program** is calling or what it may do. **Authentication** proves who; **authorization** decides what.

In a mesh, identity is a certificate tied to the pod's ServiceAccount:

```
spiffe://cluster.local/ns/orders/sa/buyer
```

### Istio ambient: the parts

| Component | Runs as | Job |
|---|---|---|
| istiod | Deployment | certificate authority; pushes configuration |
| istio-cni | DaemonSet | redirects enrolled pods' traffic into ztunnel |
| ztunnel | DaemonSet, one per node | mTLS and **L4** rules |
| waypoint | Envoy Deployment, optional | **L7**: methods, paths, headers, retries |

No sidecar is added to the pod; enrolling needs no restart.

### One request

```
buyer pod --plain--> ztunnel(node) ==mTLS "HBONE" :15008==> waypoint ==mTLS==> ztunnel(node) --plain--> api pod
                     adds buyer's identity                  checks GET?        checks certificate
```

1. The application opens an ordinary connection.
2. The node's ztunnel captures it and, using a certificate for the client's ServiceAccount, tunnels it over mutual TLS. **HBONE** is HTTP/2 `CONNECT` inside mTLS.
3. If the destination Service uses a waypoint, the tunnel goes there first and HTTP rules apply.
4. The destination ztunnel verifies the caller, applies L4 rules, and hands plain traffic to the server.

### Configuring it

```sh
kubectl label ns orders istio.io/dataplane-mode=ambient      # enrol
```

```yaml
# refuse anything that is not mTLS
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: {name: default, namespace: orders}
spec: {mtls: {mode: STRICT}}
```

A waypoint is a `Gateway` of class `istio-waypoint` (port 15008, protocol `HBONE`), **and** the namespace or Service must be labelled to use it: `istio.io/use-waypoint=<name>`. Deployed is not the same as used. `istioctl waypoint apply` does the first step.

```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: {name: api-buyer-get, namespace: orders}
spec:
  targetRefs: [{kind: Service, group: "", name: api}]     # attaches to the waypoint
  action: ALLOW
  rules:
  - from: [{source: {principals: ["cluster.local/ns/orders/sa/buyer"]}}]
    to: [{operation: {methods: [GET]}}]
```

Check its `status`: it should report that it was accepted and bound to the waypoint.

### Which proxy enforces what

This matters enormously, because ztunnel **cannot read HTTP**. A `selector`-based policy is enforced by ztunnel; if it contains L7 attributes, ztunnel skips them:

| Policy at ztunnel | Result |
|---|---|
| `ALLOW` with methods or paths | the rule never matches: **denied** |
| `DENY` with only L7 attributes | the rule never matches: **allowed** |
| `DENY` with L4 and L7 in one entry | only the L4 part applies: blocks **more** than intended |

The second row is a security hole that looks like protection. **L7 rules belong on a waypoint** (`targetRefs`).

Other rules: any `ALLOW` policy on a target denies everything it does not list; evaluation order is `CUSTOM`, then `DENY`, then `ALLOW`.

### End users

`RequestAuthentication` validates JSON Web Tokens. On its own it rejects only **invalid** tokens; a request with **no** token passes. Require one with a policy demanding `requestPrincipals`.

### Cilium's own option

Cilium has a mutual authentication feature (`authentication.mode: required`). It is **deprecated in 1.20 and removed in 1.21**; prefer a mesh for new work.

Labs: `security/06-mtls-authn`, `07-authz`

## Chapter summary

- Policy permits, encryption hides, authentication identifies.
- Cilium filters on identities; selected pods become default-deny in that direction.
- Timeout means L3/L4; 403 means L7.
- `toFQDNs` needs the DNS rule.
- WireGuard protects node to node, not same-node, not workload identity.
- ztunnel is L4; HTTP rules need a waypoint.

## Questions

1. An egress policy allows the API server's port but the pod now cannot resolve names. Why?
2. A request gets 403, not a timeout. What kind of rule, and where do you look?
3. WireGuard is on; `tcpdump` inside one node shows readable HTTP between two local pods. Broken?
4. Your `DENY` rule on `DELETE` has no effect in an ambient namespace. Why?
5. The Gateway shows `ResolvedRefs: False` on the HTTPS listener. Two causes.

**Answers.** 1. Egress became default-deny; allow UDP and TCP 53. 2. An L7 rule: Cilium HTTP policy or a waypoint `AuthorizationPolicy`; `hubble observe --protocol http`. 3. No: same-node traffic is not encrypted. 4. It is enforced by ztunnel, which skips L7 attributes; attach it to a waypoint with `targetRefs`. 5. The Secret does not exist, or it is in another namespace without a `ReferenceGrant`.
