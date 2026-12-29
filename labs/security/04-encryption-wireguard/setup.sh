source "$ROOT/lib/apps.sh"
make_ns vault
kubectl apply -n vault -f - <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: server, labels: {app: server}}
spec:
  nodeName: ckne-worker
  terminationGracePeriodSeconds: 1
  containers: [{name: web, image: nginx:1.29-alpine}]
---
apiVersion: v1
kind: Pod
metadata: {name: client, labels: {app: client}}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
wait_ready vault
