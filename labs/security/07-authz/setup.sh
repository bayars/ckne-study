source "$ROOT/lib/apps.sh"
make_ns orders
kubectl label ns orders istio.io/dataplane-mode=ambient --overwrite >/dev/null
web orders api; client orders buyer; client orders auditor
wait_ready orders
