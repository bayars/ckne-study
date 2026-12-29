kubectl apply -n nfv -f - <<'EOF'
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata: {name: data-net}
spec:
  config: '{"cniVersion":"1.0.0","type":"bridge","bridge":"br-data","ipam":{"type":"host-local","subnet":"192.168.50.0/24"}}'
EOF
for p in gen sink; do kubectl apply -n nfv -f - <<EOF
apiVersion: v1
kind: Pod
metadata: {name: $p, annotations: {k8s.v1.cni.cncf.io/networks: data-net}}
spec:
  nodeName: ckne-worker
  terminationGracePeriodSeconds: 1
  containers: [{name: c, image: busybox:1.37, command: [sleep, infinity]}]
EOF
done
kubectl wait --for=condition=Ready pod/gen pod/sink -n nfv --timeout=150s
