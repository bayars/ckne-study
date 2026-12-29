# "Outside the cluster" hosts: plain containers on the kind network, named ckne-ext-*.
# ext_host <name>: start (if needed) an nginx answering "<name>", print its IPv4.
ext_host() {
  local c=ckne-ext-$1
  if ! docker inspect "$c" >/dev/null 2>&1; then
    docker run -d --name "$c" --network kind --label ckne=ext nginx:1.29-alpine sh -c \
      "printf 'server { listen 80; location / { return 200 \"$1 from \$remote_addr\\\\n\"; } }' > /etc/nginx/conf.d/default.conf && exec nginx -g 'daemon off;'" >/dev/null
  fi
  docker inspect -f '{{(index .NetworkSettings.Networks "kind").IPAddress}}' "$c"
}
ext_remove() { docker ps -aq --filter label=ckne=ext | xargs -r docker rm -f >/dev/null 2>&1 || true; }
# dns_hosts "<ip> <name>" ...: add static records to CoreDNS. dns_reset removes them.
dns_hosts() {
  local block; block=$(printf '    hosts {\n'; printf '      %s\n' "$@"; printf '      fallthrough\n    }\n')
  kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' > "$STATE/Corefile.orig"
  B="$block" awk '/kubernetes cluster.local/ && !done {print ENVIRON["B"]; done=1} {print}' "$STATE/Corefile.orig" > "$STATE/Corefile.new"
  _set_corefile "$STATE/Corefile.new"
}
dns_reset() { [ -f "$STATE/Corefile.orig" ] && _set_corefile "$STATE/Corefile.orig" && rm -f "$STATE/Corefile.orig"; }
_set_corefile() {
  kubectl create cm coredns -n kube-system --from-file=Corefile="$1" --dry-run=client -o yaml | kubectl replace -f - >/dev/null
  kubectl rollout restart deploy/coredns -n kube-system >/dev/null && kubectl rollout status deploy/coredns -n kube-system --timeout=120s >/dev/null
}
# frr_router <router-asn> <cluster-asn>: FRR on the kind network that accepts peers from the whole
# subnet. Config is written before FRR starts (restarting FRR in place kills the container).
frr_router() {
  docker rm -f ckne-ext-router >/dev/null 2>&1 || true
  docker run -d --name ckne-ext-router --label ckne=ext --network kind --privileged \
    -e RAS="$1" -e CAS="$2" --entrypoint sh quay.io/frrouting/frr:10.4.1 -c '
    sed -i s/^bgpd=no/bgpd=yes/ /etc/frr/daemons; touch /etc/frr/vtysh.conf
    net=$(ip -o -4 addr show eth0 | awk "{print \$4}")
    printf "router bgp %s\n no bgp ebgp-requires-policy\n neighbor k peer-group\n neighbor k remote-as %s\n bgp listen range %s peer-group k\n" "$RAS" "$CAS" "$net" > /etc/frr/frr.conf
    exec /sbin/tini -- /usr/lib/frr/docker-start' >/dev/null
  local i; for i in $(seq 20); do docker exec ckne-ext-router vtysh -c 'show bgp summary' >/dev/null 2>&1 && break; sleep 2; done
  docker inspect -f '{{(index .NetworkSettings.Networks "kind").IPAddress}}' ckne-ext-router > "$STATE/router-ip"
}
