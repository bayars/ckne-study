# 1 control plane + 1 worker with Calico (IPAM exercises).
profile_create() { kind_up ckne "$ROOT/profiles/kind-bare.yaml" && source "$ROOT/lib/calico.sh" && install_calico; }
