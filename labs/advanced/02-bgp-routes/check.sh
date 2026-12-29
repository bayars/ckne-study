source "$ROOT/lib/assert.sh"
routes() { docker exec ckne-ext-router vtysh -c 'show ip route bgp'; }
lb=$(kubectl get svc site-lb -n bgp -o jsonpath='{.status.loadBalancer.ingress[0].ip}')
podcidrs() { local c r; r=$(routes); for c in $(kubectl get nodes -o jsonpath='{.items[*].spec.podCIDR}'); do grep -qF "$c" <<<"$r" || return 1; done; }
expect_ok "router learned every pod CIDR" podcidrs
expect_ok "router learned the service IP $lb" bash -c "docker exec ckne-ext-router vtysh -c 'show ip route bgp' | grep -qF '$lb/32'"
expect_ok "router reaches the service" docker exec ckne-ext-router wget -qO- -T 3 "http://$lb"
finish
