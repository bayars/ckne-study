source "$ROOT/lib/apps.sh"
# kind nodes ship only a few CNI plugins; add the standard set (bridge, macvlan, ...)
tgz="$STATE/cni-plugins-$CNI_PLUGINS_VERSION.tgz"
[ -s "$tgz" ] || curl -sSfL --max-time 300 -o "$tgz" "https://github.com/containernetworking/plugins/releases/download/$CNI_PLUGINS_VERSION/cni-plugins-linux-amd64-$CNI_PLUGINS_VERSION.tgz"
for n in ckne-control-plane ckne-worker; do docker exec -i "$n" tar -xz -C /opt/cni/bin < "$tgz"; done
# kind artifact, not part of the task: kindnet NATs bridged traffic outside the pod CIDR, which would break net1.
for n in ckne-control-plane ckne-worker; do docker exec "$n" iptables -t nat -I POSTROUTING -s 192.168.50.0/24 -d 192.168.50.0/24 -j ACCEPT; done
kubectl apply -f "$(manifest "https://raw.githubusercontent.com/k8snetworkplumbingwg/multus-cni/$MULTUS_VERSION/deployments/multus-daemonset-thick.yml")" >/dev/null
kubectl set image ds/kube-multus-ds -n kube-system kube-multus="ghcr.io/k8snetworkplumbingwg/multus-cni:$MULTUS_VERSION-thick" >/dev/null
kubectl patch ds kube-multus-ds -n kube-system --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/resources/limits/memory","value":"300Mi"}]' >/dev/null
kubectl rollout status ds/kube-multus-ds -n kube-system --timeout=600s >/dev/null
make_ns nfv
