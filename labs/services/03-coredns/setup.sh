source "$ROOT/lib/apps.sh"
make_ns dnslab; web dnslab api; client dnslab tester; wait_ready dnslab
kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' > "$STATE/Corefile.orig"
