# Appendix D: Deep dive: why ztunnel produces no trace spans

**Claim:** in Istio ambient, trace spans for your HTTP requests come from a **waypoint** (or gateway). ztunnel sends nothing to your tracing backend.

Checked on Istio 1.32.2. No documentation page states this in one sentence; it follows from the pages below, from the source, and from the experiment, which you can repeat.

## 1. The idea
| | ztunnel | waypoint |
|---|---|---|
| What it is | per-node proxy written in Rust | Envoy, deployed by a `Gateway` resource |
| Reads | TCP connections: addresses, ports, identities | HTTP requests: method, path, headers |
| Tunnel | wraps your bytes in HBONE (mTLS + HTTP/2 CONNECT) | terminates HBONE, parses HTTP, opens a new tunnel |
| Telemetry | TCP metrics, one log line per connection | HTTP metrics, access logs, **spans** |

A span describes one **request**: when it started, how long it took, its parent. ztunnel never parses your request, so it has nothing to put in a span. One long connection may carry thousands of requests and ztunnel sees one stream of bytes.

## 2. Read
| Source | What to look for |
|---|---|
| [Waypoint proxy](https://istio.io/latest/docs/ambient/usage/waypoint/) | "Observability: HTTP metrics, access logging, tracing" is listed as an L7 feature that needs a waypoint |
| [HBONE](https://istio.io/latest/docs/ambient/architecture/hbone/) | the tunnel carries your traffic "without altering the underlying application traffic stream" |
| [Data plane](https://istio.io/latest/docs/ambient/architecture/data-plane/) | where ztunnel and waypoints sit on the path |
| [L4 policy](https://istio.io/latest/docs/ambient/usage/l4-policy/) | the same L4/L7 split applied to authorization |
| [Tracing overview](https://istio.io/latest/docs/tasks/observability/distributed-tracing/overview/) | Istio tracing is Envoy's tracing feature, and ztunnel is not Envoy |
| [ztunnel architecture](https://github.com/istio/ztunnel/blob/1.32.2/ARCHITECTURE.md) | ztunnel's stated scope |
| [W3C Trace Context](https://www.w3.org/TR/trace-context/) | the `traceparent` format: `version-traceid-parentid-flags` |

### In the source
- `Cargo.toml` has `tracing`, Rust's **logging** library. There is no OpenTelemetry, Zipkin or Jaeger dependency, so ztunnel has no way to export spans.
- [`src/proxy.rs`, `TraceParent`](https://github.com/istio/ztunnel/blob/1.32.2/src/proxy.rs#L564-L592): ztunnel **does** make a `traceparent`, with random IDs and flags `00` (not sampled).
- [`src/proxy/outbound.rs`](https://github.com/istio/ztunnel/blob/1.32.2/src/proxy/outbound.rs#L109): a new one per client connection, sent as a header on the tunnel's `CONNECT` request, not inside your request.
- [`src/proxy/inbound.rs`](https://github.com/istio/ztunnel/blob/1.32.2/src/proxy/inbound.rs#L227): the receiving ztunnel reads it back and writes it into its own log lines.

So the name is misleading: it is a **log correlation ID** for one connection, not a distributed trace.

## 3. Reproduce
About 15 minutes. Run from the repository root.

```sh
./lab.sh up observability/02-tracing
export KUBECONFIG=$PWD/.kubeconfig
```
You get namespace `trace` in ambient mode: `load` calls `frontend -> catalog -> inventory`, plus Jaeger. A waypoint is deployed but **not used** yet.

### Add a server that shows the headers it receives
```sh
kubectl apply -f booklets/examples/ztunnel-echo.yaml
kubectl wait --for=condition=Ready pod/echo -n trace --timeout=200s
```

### Turn tracing on, 100%
```sh
kubectl apply -f - <<'EOF'
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata: {name: tracing, namespace: istio-system}
spec:
  tracing:
  - providers: [{name: jaeger}]
    randomSamplingPercentage: 100
EOF
```

### Experiment A: ztunnel only
```sh
sleep 30
kubectl exec -n trace load -- curl -s http://jaeger.observability:16686/api/v3/services; echo
kubectl exec -n trace load -- curl -s http://echo
kubectl exec -n trace load -- curl -s -H 'traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01' http://echo
```
Expect:
- `{"services":[]}`: all that traffic, tracing at 100%, and not one span.
- the first `echo` shows **no** `traceparent`: ztunnel adds none to your request.
- the second shows **exactly** the header you sent, same parent ID: it passed through untouched.

### Experiment B: send it through the waypoint
```sh
kubectl label ns trace istio.io/use-waypoint=waypoint --overwrite
sleep 30
kubectl exec -n trace load -- curl -s http://jaeger.observability:16686/api/v3/services; echo
kubectl exec -n trace load -- curl -s -H 'traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01' http://echo
```
Expect:
- `frontend`, `catalog` and `inventory` appear (`jaeger` is Jaeger tracing itself).
- `echo` now shows lowercase headers, `x-request-id` and `x-forwarded-proto`: a proxy parsed and rewrote the request.
- `traceparent` keeps **your trace ID** but has a **new parent ID**: the waypoint inserted its own span.

Who made the spans? Look for `telemetry.sdk.name: envoy` and `node_id: waypoint~...`:
```sh
kubectl exec -n trace load -- curl -s -G http://jaeger.observability:16686/api/v3/traces \
  --data-urlencode query.service_name=frontend.trace.svc.cluster.local \
  --data-urlencode "query.start_time_min=$(date -u -d '-1 min' +%Y-%m-%dT%H:%M:%SZ)" \
  --data-urlencode "query.start_time_max=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --data-urlencode query.search_depth=2 | grep -oE '"(telemetry.sdk.name|node_id)","value":\{"stringValue":"[^"]*' | sort -u
```
Or browse them: `kubectl -n observability port-forward deploy/jaeger 16686`, then http://localhost:16686.

### Experiment C: what ztunnel's ID is for
Turn on debug logs in every ztunnel (its admin port only listens inside the pod, so port-forward):
```sh
for z in $(kubectl get pod -n istio-system -l app=ztunnel -o name); do
  kubectl port-forward -n istio-system $z 15999:15000 >/dev/null & p=$!; sleep 2
  curl -s -X POST 'http://127.0.0.1:15999/logging?level=info,ztunnel::proxy=debug,proxy=debug'
  kill $p; wait $p 2>/dev/null
done
kubectl label ns trace istio.io/use-waypoint-
sleep 5
kubectl exec -n trace load -- curl -s -o /dev/null http://echo
sleep 3
kubectl logs -n istio-system -l app=ztunnel --since=10s --tail=-1 | grep -E '(outbound|inbound)\{id=' | grep -E 'connection started|received request'
```
Pick an `id` from an `outbound{id=...}` line and find the same one on an `inbound{id=...}` line: client side and server side of one connection. That is all the ID does. Put the logs back with `kubectl rollout restart ds/ztunnel -n istio-system`.

### Experiment D: remove the waypoint again
The waypoint label is now off. Ask for spans from the last 20 seconds:
```sh
sleep 30
kubectl exec -n trace load -- curl -s -G http://jaeger.observability:16686/api/v3/traces \
  --data-urlencode query.service_name=frontend.trace.svc.cluster.local \
  --data-urlencode "query.start_time_min=$(date -u -d '-20 sec' +%Y-%m-%dT%H:%M:%SZ)" \
  --data-urlencode "query.start_time_max=$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --data-urlencode query.search_depth=5; echo
```
Expect `No traces found`.

```sh
./lab.sh down
```

## 4. Discover more
- Label only the `catalog` Service with `istio.io/use-waypoint=waypoint`. Which spans do you get, and what is missing?
- The apps here copy `traceparent` because nginx forwards request headers. What would the trace look like if `catalog` dropped it?
- Add `accessLogging` to the `Telemetry` resource. Does anything change in ztunnel's log? Why not?
- Watch ztunnel's TCP metrics on port 15020 (`istio_tcp_connections_opened_total`). Which questions can they answer that spans cannot, and the reverse?

## 5. In the exam
"No traces" in an ambient namespace: check, in order, that the traffic **uses** a waypoint (`use-waypoint` label, not just a deployed Gateway), that a `Telemetry` resource enables a provider with sampling above zero, and that the applications forward the headers.
