# 1 control plane + 1 worker, kind default CNI and kube-proxy, Istio ambient.
profile_create() {
  kind_up ckne "$ROOT/profiles/kind-default.yaml" && gateway_crds || return 1
  local repo=https://blob.istio.io/istio-release/charts
  helm_istio() { retry helm upgrade --install "$1" "$(chart "$repo" "$2" "$ISTIO_VERSION")" --kube-context kind-ckne -n istio-system --create-namespace --wait --timeout 5m "${@:3}" >/dev/null; }
  helm_istio istio-base base && helm_istio istiod istiod --set profile=ambient --set resources.requests.memory=256Mi --set resources.requests.cpu=100m &&
  helm_istio istio-cni cni --set profile=ambient && helm_istio ztunnel ztunnel --set resources.requests.memory=128Mi --set resources.requests.cpu=50m || return 1
  # istiod reports ready before its validating webhook answers; applying too early fails
  local i; for i in $(seq 60); do
    printf 'apiVersion: networking.istio.io/v1\nkind: DestinationRule\nmetadata: {name: probe, namespace: default}\nspec: {host: probe}\n' |
      kubectl apply --dry-run=server -f - >/dev/null 2>&1 && return 0
    sleep 3
  done
  echo "istio webhook did not become ready" >&2; return 1
}
