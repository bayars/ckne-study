kubectl apply -f - <<'EOF'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: store-l7, namespace: l7}
spec:
  endpointSelector: {matchLabels: {app: store}}
  ingress:
  - fromEndpoints: [{matchLabels: {app: reader}}]
    toPorts:
    - ports: [{port: "80", protocol: TCP}]
      rules:
        http: [{method: GET, path: "/public"}]
EOF
