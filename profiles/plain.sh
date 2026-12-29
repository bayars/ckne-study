# 1 control plane + 1 worker, kind default CNI (kindnet) and kube-proxy.
profile_create() { kind_up ckne "$ROOT/profiles/kind-default.yaml"; }
