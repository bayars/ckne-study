source "$ROOT/lib/cluster.sh"; source "$ROOT/lib/calico.sh"
install_calico
# A pool that already exists (your own install) can only be changed once the Calico API server runs.
kubectl apply -f - <<'EOF'
apiVersion: operator.tigera.io/v1
kind: APIServer
metadata: {name: default}
spec: {}
EOF
mode() { kubectl get ippools.crd.projectcalico.org -o jsonpath='{range .items[?(@.spec.cidr=="10.244.0.0/16")]}{.spec.vxlanMode}{end}'; }
for i in $(seq 60); do [ "$(mode)" = Always ] && break; sleep 5; done
echo "IP pool 10.244.0.0/16 vxlanMode: $(mode)"
