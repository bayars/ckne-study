source "$ROOT/lib/apps.sh"
make_ns apps; web apps orders
kubectl patch cm orders-conf -n apps -p '{"data":{"default.conf":"server { listen 127.0.0.1:80; location / { return 200 \"orders\\n\"; } }\n"}}' >/dev/null
kubectl patch deploy orders -n apps --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/readinessProbe"}]' >/dev/null
kubectl rollout restart deploy/orders -n apps >/dev/null; kubectl rollout status deploy/orders -n apps --timeout=120s >/dev/null
kubectl apply -n apps -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: shopper}
spec:
  dnsPolicy: Default
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
kubectl wait --for=condition=Ready pod/shopper -n apps --timeout=120s >/dev/null
kubectl patch svc kube-dns -n kube-system --type=merge -p '{"spec":{"selector":{"k8s-app":"coredns"}}}' >/dev/null
