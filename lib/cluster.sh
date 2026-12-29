# Cluster profiles. profiles/<name>.sh defines CLUSTERS=(...) and profile_create.
# retry cmd...: downloads reset now and then; three attempts before giving up.
retry() { local i; for i in 1 2 3; do "$@" && return 0; [ $i -lt 3 ] && sleep "${RETRY_DELAY:-10}"; done; return 1; }
cluster_names() { kind get clusters 2>/dev/null | grep -xE 'ckne|ckne-east|ckne-west' || true; }
cluster_exists() { [ -n "$(cluster_names)" ]; }
current_profile() { cat "$STATE/profile" 2>/dev/null; }
avail_mb() { echo "${CKNE_AVAIL_MB:-$(awk '/MemAvailable/{print int($2/1024)}' /proc/meminfo)}"; }
delete_cluster() { docker ps -aq --filter label=ckne=ext | xargs -r docker rm -f >/dev/null 2>&1; local c; for c in $(cluster_names); do kind delete cluster --name "$c" --kubeconfig "$KUBECONFIG"; done; rm -f "$STATE/profile" "$STATE/active"; }
# Some hosts (WireGuard/VPN tools) set src_valid_mark=1 and kind nodes inherit it. It makes
# the kernel drop every packet Cilium redirects to its L7 or DNS proxy. Nodes only, not the host.
# Image cache: one pull-through registry per upstream, so a rebuilt cluster downloads nothing twice.
# Data lives in docker volumes ckne-cache-*; './lab.sh down' only stops the containers.
CACHES="docker.io=https://registry-1.docker.io quay.io=https://quay.io ghcr.io=https://ghcr.io registry.k8s.io=https://registry.k8s.io"
cache_up() {
  local e h c; for e in $CACHES; do h=${e%%=*}; c=ckne-cache-${h//./-}
    docker start "$c" >/dev/null 2>&1 || docker run -d --name "$c" --network kind -v "$c:/var/lib/registry" -e REGISTRY_PROXY_REMOTEURL="${e#*=}" registry:2 >/dev/null 2>&1 || echo "warning: image cache for $h not started" >&2
  done
}
cache_stop() { docker ps -q --filter name=ckne-cache- | xargs -r docker stop >/dev/null 2>&1 || true; }
# Point the nodes' containerd at the cache; it falls back to the real registry if the cache is down.
use_cache() {
  local n e h; cache_up
  for n in $(kind get nodes --name "$1"); do for e in $CACHES; do h=${e%%=*}
    printf 'server = "%s"\n[host."http://ckne-cache-%s:5000"]\n  capabilities = ["pull", "resolve"]\n' "${e#*=}" "${h//./-}" | docker exec -i "$n" sh -c "mkdir -p /etc/containerd/certs.d/$h && cat > /etc/containerd/certs.d/$h/hosts.toml"
  done; done
}
tune_nodes() { local c n; for c in $(cluster_names); do for n in $(kind get nodes --name "$c"); do docker exec "$n" sh -c 'echo 0 > /proc/sys/net/ipv4/conf/all/src_valid_mark'; done; done; }
ensure_cluster() {
  local profile=$1 need=$2 have c
  if [ "$(current_profile)" = "$profile" ] && cluster_exists; then tune_nodes; return 0; fi
  # Memory held by our own cluster is freed before the new one starts.
  have=$(avail_mb)
  cluster_exists && have=$((have + 2500))
  if [ "$have" -lt "$need" ]; then
    echo "not enough memory: need ${need} MB, about ${have} MB available." >&2
    echo "Largest running containers (stop what you can):" >&2
    [ -z "${CKNE_AVAIL_MB:-}" ] && docker stats --no-stream --format '  {{.MemUsage}}  {{.Name}}' 2>/dev/null | sort -hr | head -5 >&2
    return 3
  fi
  source "$ROOT/profiles/$profile.sh"
  delete_cluster
  profile_create || { echo "cluster creation failed" >&2; return 1; }
  mkdir -p "$STATE"; echo "$profile" > "$STATE/profile"
}
kind_up() { kind create cluster --name "$1" --image "$NODE_IMAGE" --config "$2" --kubeconfig "$KUBECONFIG" && tune_nodes && use_cache "$1"; }
gateway_crds() { retry kubectl apply --server-side -f "$(manifest "https://github.com/kubernetes-sigs/gateway-api/releases/download/$GATEWAY_API_VERSION/standard-install.yaml")" >/dev/null; }
# install_cilium <context> <extra helm args...>
install_cilium() {
  local ctx=$1; shift
  retry helm upgrade --install cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" \
    --kube-context "$ctx" -n kube-system --set kubeProxyReplacement=true \
    --set k8sServiceHost="${ctx#kind-}-control-plane" --set k8sServicePort=6443 \
    --set ipam.mode=kubernetes --set operator.replicas=1 "$@" >/dev/null || return 1
  kubectl --context "$ctx" -n kube-system rollout status ds/cilium --timeout=600s
  kubectl --context "$ctx" wait --for=condition=Ready nodes --all --timeout=600s
  kubectl --context "$ctx" -n kube-system rollout status deploy/coredns --timeout=180s
}
