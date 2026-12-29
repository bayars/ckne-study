# 1 control plane + 1 worker with kube-proxy but NO CNI. Nodes stay NotReady until you install one.
profile_create() { kind_up ckne "$ROOT/profiles/kind-bare.yaml"; }
