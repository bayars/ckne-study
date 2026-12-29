source "$ROOT/lib/apps.sh"
make_ns wire
kubectl apply -n wire -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: server}
spec:
  nodeName: ckne-worker
  terminationGracePeriodSeconds: 1
  containers: [{name: web, image: nginx:1.29-alpine}]
---
apiVersion: v1
kind: Pod
metadata: {name: client}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
wait_ready wire
ip=$(kubectl get pod server -n wire -o jsonpath='{.status.podIP}')
echo "$ip" > "$STATE/server-ip"
docker exec ckne-worker iptables -I FORWARD 1 -d "$ip" -p tcp --dport 80 -j DROP
docker exec ckne-control-plane ip route add blackhole "$ip/32"
