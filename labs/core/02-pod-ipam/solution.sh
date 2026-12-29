kubectl apply -f - <<'EOF'
apiVersion: crd.projectcalico.org/v1
kind: IPPool
metadata: {name: finance-pool}
spec: {cidr: 10.245.0.0/24, blockSize: 28, vxlanMode: Always, ipipMode: Never, natOutgoing: true, nodeSelector: all()}
EOF
kubectl annotate ns finance cni.projectcalico.org/ipv4pools='["finance-pool"]' --overwrite
kubectl create deployment ledger -n finance --image=nginx:1.29-alpine --replicas=3
kubectl rollout status deploy/ledger -n finance --timeout=150s
kubectl create cm answer -n finance --from-literal=block-size=16
