source "$ROOT/lib/assert.sh"
j() { kubectl get svc "$1" -n front -o jsonpath="{$2}"; }
ip() { j portal '.status.loadBalancer.ingress[0].ip'; }
hit() { docker exec ckne-ext-outsider curl -sf -m 3 "http://$(ip)"; }
sticky() { [ "$(j portal .spec.sessionAffinity)" = ClientIP ] || return 1; local a; a=$(for i in $(seq 20); do hit || return 1; done | sort -u | wc -l); [ "$a" -eq 1 ]; }
headless() { [ "$(j portal-headless .spec.clusterIP)" = None ] && [ "$(kubectl get endpointslice -n front -l kubernetes.io/service-name=portal-headless -o jsonpath='{.items[*].endpoints[*].addresses[0]}' | wc -w)" -eq 2 ]; }
expect_ok "type is LoadBalancer"       bash -c '[ "$(kubectl get svc portal -n front -o jsonpath={.spec.type})" = LoadBalancer ]'
expect_ok "external host reaches the LB IP" hit
expect_ok "L2-announced Service uses externalTrafficPolicy Cluster" bash -c '[ "$(kubectl get svc portal -n front -o jsonpath={.spec.externalTrafficPolicy})" = Cluster ]'
# the outsider's own address must show up in the backend's access log
realip() {
  local me node port m=src$RANDOM
  me=$(docker inspect -f '{{(index .NetworkSettings.Networks "kind").IPAddress}}' ckne-ext-outsider)
  node=$(kubectl get node ckne-worker -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}' | awk '{print $1}')
  [ "$(j portal-direct '.spec.type} {.spec.externalTrafficPolicy')" = "NodePort Local" ] || return 1
  port=$(j portal-direct '.spec.ports[0].nodePort')
  docker exec ckne-ext-outsider curl -sf -m 3 "http://$node:$port/$m" >/dev/null || return 1
  sleep 1; kubectl logs -n front -l app=portal --tail=-1 --since=60s | grep "/$m " | grep -q "^$me "
}
expect_ok "NodePort portal-direct shows the real client IP" realip
expect_ok "session affinity: one pod"  sticky
expect_ok "headless Service returns both pods" headless
finish
