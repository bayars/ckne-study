source "$ROOT/lib/apps.sh"
make_ns monitoring; make_ns market
web market catalog
for c in cart search crawler-7; do client market $c; done
wait_ready market
kubectl apply -f - >/dev/null <<'EOF'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: catalog, namespace: market}
spec:
  endpointSelector: {matchLabels: {app: catalog}}
  ingress:
  - fromEndpoints: [{matchLabels: {app: cart}}, {matchLabels: {app: search}}]
EOF
for c in cart search crawler-7; do kubectl exec -n market $c -- sh -c '(while true; do curl -s -m 1 -o /dev/null http://catalog; sleep 2; done) >/dev/null 2>&1 &'; done
sed "s/PROM_VERSION/$PROMETHEUS_VERSION/" "$ROOT/labs/observability/01-hubble-metrics/prometheus.yaml" | kubectl apply -f - >/dev/null
kubectl rollout status deploy/prometheus -n monitoring --timeout=600s >/dev/null
