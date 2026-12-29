source "$ROOT/lib/apps.sh"; source "$ROOT/lib/gateway.sh"; source "$ROOT/lib/ext.sh"
lb_pool
frr_router 65000 65001
make_ns bgp; web bgp site 2
kubectl expose deploy site -n bgp --name=site-lb --type=LoadBalancer --port=80 >/dev/null
wait_ready bgp
echo "BGP router: $(cat "$STATE/router-ip"), ASN 65000. Your cluster ASN: 65001."
