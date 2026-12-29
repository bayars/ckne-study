# Two single-node clusters, ckne-east and ckne-west, each with Cilium and a shared CA.
profile_create() {
  local n id
  for n in east west; do
    id=1; [ $n = west ] && id=2
    printf 'kind: Cluster\napiVersion: kind.x-k8s.io/v1alpha4\nnetworking: {disableDefaultCNI: true, kubeProxyMode: none, podSubnet: 10.%s.0.0/16, serviceSubnet: 10.%s.0.0/16}\nnodes: [{role: control-plane}]\nkubeadmConfigPatches: ["kind: KubeletConfiguration\\nserializeImagePulls: false"]\n' $((id*10)) $((100+id)) > "$STATE/kind-$n.yaml"
    kind_up ckne-$n "$STATE/kind-$n.yaml" || return 1
    [ $n = west ] && kubectl --context kind-ckne-east get secret cilium-ca -n kube-system -o yaml | grep -vE 'uid|resourceVersion|creationTimestamp' | kubectl --context kind-ckne-west apply -f - >/dev/null
    install_cilium kind-ckne-$n --set cluster.name=$n --set cluster.id=$id --set envoy.enabled=false \
      --set ipam.operator.clusterPoolIPv4PodCIDRList=10.$((id*10)).0.0/16 || return 1
  done
  kubectl config use-context kind-ckne-east >/dev/null
}
