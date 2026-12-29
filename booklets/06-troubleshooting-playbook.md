# Appendix A: Troubleshooting playbook

Symptom first. Each step says what it proves, so you can stop as soon as one fails.

## A request times out
A timeout means packets are dropped or sent somewhere that never answers.

| Step | Command | If it fails |
|---|---|---|
| 1. Is the server healthy? | `kubectl get pod -o wide`, `kubectl get endpointslice -l kubernetes.io/service-name=S` | readiness, selector |
| 2. Pod IP from the client | `kubectl exec C -- curl -m 3 http://PODIP` | network or policy (go to 3). If it works, the Service layer is the problem |
| 3. Policy? | `kubectl get netpol,cnp,ccnp -A`; `hubble observe --verdict DROPPED` | fix the policy; check **both** egress of the client and ingress of the server |
| 4. Same node vs other node | compare two server pods | only cross-node: routes, tunnel port, MTU, encryption peers |
| 5. On the node | `ip route get PODIP`, `iptables -vnL FORWARD`, `tcpdump -i any host PODIP` | blackhole route, DROP rule |

## Connection refused immediately
Something answered "no".
1. Endpoints empty: selector does not match, or no pod is ready.
2. `targetPort` differs from the container port.
3. The application listens on `127.0.0.1` only.

## Could not resolve host
1. `kubectl exec C -- cat /etc/resolv.conf`: is the nameserver the kube-dns Service IP? If not, check `dnsPolicy`.
2. `nslookup name.ns.svc.cluster.local.`: cluster names fail = CoreDNS or its Service; only short names fail = search domains.
3. `kubectl get endpointslice -n kube-system -l kubernetes.io/service-name=kube-dns`
4. `kubectl logs -n kube-system -l k8s-app=kube-dns`: a Corefile syntax error crash-loops it.
5. Egress policy on the client: UDP **and** TCP 53.

## HTTP error codes
| Code | Usual source |
|---|---|
| 403 `Access denied` | Cilium L7 rule, or an Istio AuthorizationPolicy at the waypoint |
| 404 from Envoy | no HTTPRoute matched: hostname, path, or route not attached |
| 500 from a gateway | route's backend reference is invalid |
| 503 from a gateway | backend has no healthy endpoints, or TLS mismatch to the backend |

## A Gateway or route does nothing
Read status, not spec:
```sh
kubectl get gateway G -o yaml    # conditions Accepted, Programmed; listeners[].conditions ResolvedRefs
kubectl get httproute R -o yaml  # status.parents[].conditions
```
| Reason | Meaning |
|---|---|
| `NotAllowedByListeners` | route's namespace not permitted by `allowedRoutes` |
| `RefNotPermitted` | cross-namespace reference without a ReferenceGrant |
| `BackendNotFound` | wrong Service name (check the port too) |
| `NoMatchingListenerHostname` | route hostname and listener hostname do not intersect |

## Cilium health
```sh
kubectl -n kube-system get pod -l k8s-app=cilium
kubectl -n kube-system exec ds/cilium -- cilium-dbg status --verbose
kubectl -n kube-system exec ds/cilium -- cilium-dbg endpoint list      # identity and enforcement per pod
kubectl -n kube-system exec ds/cilium -- cilium-dbg service list
kubectl -n kube-system exec ds/cilium -- cilium-dbg monitor --type drop
```
`ds/cilium` picks **one** agent. For a problem on a given node, find that node's pod first.

## Istio ambient health
```sh
kubectl get ns --show-labels | grep dataplane-mode
kubectl -n istio-system logs ds/ztunnel | grep -i error     # also shows source and destination identity
kubectl get gateway -n NS                                   # waypoint Programmed?
kubectl get ns NS -o yaml | grep use-waypoint               # deployed is not the same as used
```
