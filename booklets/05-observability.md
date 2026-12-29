# 5. Observability (15%)

Everything so far has been about making traffic flow. This chapter is about **seeing** it: without that, troubleshooting is guessing.

| Signal | Question it answers | Example |
|---|---|---|
| Metrics | how much, how often, is it getting worse? | drops per second |
| Traces | where did **this request** spend its time? | three services, one slow |
| Logs and flows | what exactly happened? | pod A was denied to pod B at 10:02 |

Use them in that order: metrics say **that** something is wrong and roughly where, traces say **which hop**, logs say **why**.

## Network health from metrics

### The pipeline

```
 packets -> eBPF -> Hubble (in cilium-agent) -> flows --counted--> metrics on :9965
                                                  |                     |
                                                  v                     v scraped every few seconds
                                          Hubble Relay -> CLI/UI    Prometheus -> PromQL -> graphs, alerts
```

1. The data plane sees every packet. **Hubble** turns those events into **flows**: who, to whom, which identities, forwarded or dropped and why.
2. The agent counts flows into **metrics** and serves them on every node, port 9965.
3. **Prometheus** finds the targets through the Kubernetes API and **scrapes** them.
4. You query with **PromQL**.

Hubble Relay merges all nodes' flows for live viewing; without it a CLI sees only its own node.

### What the raw data looks like

```console
$ curl -s http://<node>:9965/metrics | grep hubble_
hubble_flows_processed_total{protocol="TCP",type="Trace",verdict="FORWARDED",...} 25
hubble_flows_processed_total{protocol="ICMPv6",type="Drop",verdict="DROPPED",...} 3
hubble_drop_total{protocol="ICMPv6",reason="UNSUPPORTED_L3_PROTOCOL",source="",destination=""} 3
hubble_tcp_flags_total{family="IPv4",flag="SYN"} 4
hubble_tcp_flags_total{family="IPv4",flag="SYN-ACK"} 4
hubble_tcp_flags_total{family="IPv4",flag="RST"} 1
```

Each line is a **counter**: it only goes up. A single value means little; its **rate of change** is the signal. SYNs without matching SYN-ACKs mean connections are not being answered. `reason` on a drop is the diagnosis.

### Turning it on

Hubble metrics are **off by default**:

```sh
helm upgrade cilium cilium/cilium -n kube-system --reuse-values \
  --set 'hubble.metrics.enabled={dns,tcp,flow,drop,httpV2}'
kubectl -n kube-system rollout restart ds/cilium
```

Add labels to make them useful: `drop:sourceContext=pod;destinationContext=pod`. Every label multiplies the number of stored series (**cardinality**), so add only what you will query.

**Enabled but empty?** `httpV2` sees only traffic passing the L7 proxy, and `hubble_dns_*` series appear only where a DNS L7 rule sends queries through the DNS proxy.

### PromQL you should be able to write

```promql
sum by (source, destination, reason) (rate(hubble_drop_total[5m]))
sum by (rcode) (rate(hubble_dns_responses_total[5m]))
sum by (destination_workload) (rate(istio_tcp_connections_opened_total[5m]))
histogram_quantile(0.95, sum by (le, destination_service)
  (rate(istio_request_duration_milliseconds_bucket[5m])))
```

Pattern: `rate()` turns a counter into "per second"; `sum by (...)` chooses the breakdown; `histogram_quantile` gives percentiles from `_bucket` series (keep `le` in the `by`).

Also useful: `cilium_drop_count_total`, `coredns_dns_requests_total`, `coredns_dns_responses_total`.

Lab: `observability/01-hubble-metrics`

## End-to-end performance with tracing

### What a trace is

One request's journey as a tree of timed steps (**spans**):

```
frontend   |==================================================| 520 ms
  catalog    |===============================================|  515 ms
    inventory   |============================================|  505 ms   <- own time is here
```

The slow component is the one with large **own** time, not the one with the long bar: `frontend` is long only because it waits.

### What happens at runtime

1. The first proxy or application creates a trace ID and writes it in the `traceparent` header.
2. Each hop creates a child span and passes the header on.
3. Proxies and SDKs send spans to a **collector** (OTLP, port 4317).
4. The backend (here Jaeger) groups spans by trace ID and draws the tree.

```
traceparent: 00-4bf92f3577b34da6a3ce929d0e0e4736-00f067aa0ba902b7-01
             ver |------------ trace id ------| |-- parent id --| sampled
```

**The application must copy this header** from each incoming request to its outgoing ones. A mesh cannot know which outgoing call belongs to which incoming one. Without propagation you get several short, unrelated traces.

### In Istio

```yaml
# meshConfig: where to send
extensionProviders:
- name: jaeger
  opentelemetry: {service: jaeger.observability.svc.cluster.local, port: 4317}
---
# Telemetry: switch it on
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata: {name: tracing, namespace: istio-system}
spec:
  tracing:
  - providers: [{name: jaeger}]
    randomSamplingPercentage: 100
```

Default sampling is low; set 100 while debugging, lower it afterwards.

In ambient mode the **waypoint** creates the HTTP spans. ztunnel works at L4 and creates none, so traffic that does not pass a waypoint or gateway leaves no trace. See and reproduce it in appendix D.

"No traces at all": is the traffic using a waypoint, is a `Telemetry` resource enabling a provider, is sampling above zero?

### Without tracing

```sh
curl -o /dev/null -s -w 'dns=%{time_namelookup} tcp=%{time_connect} first=%{time_starttransfer} total=%{time_total}\n' http://shop
# dns=0.000453 tcp=0.000535 first=0.000670 total=0.000708
```

The times are **since the start**, so subtract: TCP handshake = tcp − dns; server thinking time ≈ first − tcp. A large `dns` points at search domains or CoreDNS; a large handshake at the network; a large wait for the first byte at the application.

Lab: `observability/02-tracing`

## Auditing traffic with logs

### What it is

A record of who talked to whom, for debugging and for security review.

| Source | Sees | Kept |
|---|---|---|
| Hubble flows | L3/L4 verdicts; DNS and HTTP where an L7 rule proxies them | a ring buffer in memory: **old flows are overwritten** unless exported |
| ztunnel access log | every mesh connection with both identities | pod log |
| waypoint or gateway access log | each HTTP request | if enabled with `Telemetry` |
| CoreDNS `log` | each query | if the plugin is on |

L7 detail has a price: traffic must pass through a proxy.

### Reading a ztunnel line

```
info access connection complete
  src.workload="load" src.identity="spiffe://cluster.local/ns/trace/sa/default"
  dst.addr=10.244.1.11:15008 dst.hbone_addr=10.244.1.11:80
  dst.service="echo.trace.svc.cluster.local" direction="outbound"
  bytes_sent=68 bytes_recv=160 duration="0ms"
```

Who (with proof: the identity comes from a certificate), to what (`hbone_addr` is the real target port; `15008` is the tunnel), how much and how long. It is written **when the connection closes**, so a long-lived connection is not there yet.

### Commands

```sh
hubble observe -n NS --verdict DROPPED          # also --protocol dns|http, --to-pod NS/POD, -o json
kubectl logs -n istio-system ds/ztunnel         # ds/ picks ONE pod; use -l app=ztunnel for all
kubectl logs -n kube-system -l k8s-app=kube-dns
```

- Keep flows: Helm `hubble.export.static.enabled=true` writes JSON to a file on each node.
- Test a policy without enforcing it: policy audit mode (`policyAuditMode=true`), then look for `verdict: AUDIT`.
- Istio HTTP access logs: `Telemetry` with `accessLogging: [{providers: [{name: envoy}]}]`.

### Worked task

> *"Find which pod is being denied access to `db` and record it."*

1. `hubble observe --to-pod NS/db --verdict DROPPED` on **every** agent (or through Relay).
2. Read the source pod and direction.
3. Record what was asked. Do not "fix" the policy unless the task says so: an audit task wants the finding.

Lab: `observability/03-audit-logs`

## Chapter summary

- Metrics say that, traces say where, logs say why.
- Counters need `rate()`; labels cost cardinality.
- Traces need header propagation; in ambient, a waypoint.
- Hubble forgets; export if you need history.
- Each agent and each ztunnel sees only its own node.

## Questions

1. `hubble_dns_queries_total` is empty although DNS metrics are enabled. Why?
2. One request shows as three separate traces. Why?
3. You query `hubble_drop_total` and see 3000. Is there a problem now?
4. You find no ztunnel log line for a connection you know is open. Why?

**Answers.** 1. No DNS L7 rule, so queries do not pass the DNS proxy. 2. An application is not forwarding `traceparent`. 3. Unknown: it is a running total; look at `rate()`. 4. The line is written on completion (and check the ztunnel on the right node).
