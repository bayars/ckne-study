kubectl label ns trace istio.io/use-waypoint=waypoint --overwrite
kubectl apply -f - <<'EOF'
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata: {name: tracing, namespace: istio-system}
spec:
  tracing:
  - providers: [{name: jaeger}]
    randomSamplingPercentage: 100
EOF
kubectl create cm answer -n trace --from-literal=slow=inventory
