# Trace a slow request end to end

In namespace `trace` (Istio ambient, waypoint deployed), `load` calls
`frontend -> catalog -> inventory` and every request is slow.

1. Send the namespace's traffic through the waypoint.
2. Turn on tracing at 100% sampling with a `Telemetry` resource. The mesh already defines
   the extension provider `jaeger`.
3. Read the traces: `kubectl -n observability port-forward deploy/jaeger 16686`
4. Record which service adds the latency:
   `kubectl create cm answer -n trace --from-literal=slow=<service>`
