# 1 control plane + 1 worker, Cilium as CNI and kube-proxy replacement.
profile_create() {
  kind_up ckne "$ROOT/profiles/kind-nocni.yaml" && gateway_crds || return 1
  install_cilium kind-ckne \
    --set gatewayAPI.enabled=true --set l7Proxy=true \
    --set hubble.relay.enabled=true \
    --set l2announcements.enabled=true --set bgpControlPlane.enabled=true \
    --set egressGateway.enabled=true --set bpf.masquerade=true
}
