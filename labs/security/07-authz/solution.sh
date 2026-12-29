kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: waypoint
  namespace: orders
  labels: {istio.io/waypoint-for: service}
spec:
  gatewayClassName: istio-waypoint
  listeners: [{name: mesh, port: 15008, protocol: HBONE}]
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: {name: api-buyer-get, namespace: orders}
spec:
  targetRefs: [{kind: Service, group: "", name: api}]
  action: ALLOW
  rules:
  - from: [{source: {principals: ["cluster.local/ns/orders/sa/buyer"]}}]
    to: [{operation: {methods: [GET]}}]
EOF
kubectl label ns orders istio.io/use-waypoint=waypoint --overwrite
kubectl wait --for=condition=Programmed gateway/waypoint -n orders --timeout=180s
