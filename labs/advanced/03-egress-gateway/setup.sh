source "$ROOT/lib/apps.sh"; source "$ROOT/lib/ext.sh"
ext_host bank > "$STATE/bank-ip"
pod() { kubectl apply -n "$1" -f - >/dev/null <<EOF
apiVersion: v1
kind: Pod
metadata: {name: app, labels: {app: app}}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
}
make_ns payments; make_ns analytics; pod payments; pod analytics
wait_ready payments; wait_ready analytics
echo "partner bank server: $(cat "$STATE/bank-ip") (only trusts the worker node's IP)"
