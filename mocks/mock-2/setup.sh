source "$ROOT/lib/apps.sh"
kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' > "$STATE/Corefile.orig"
# Multus + CNI plugins
tgz="$STATE/cni-plugins-$CNI_PLUGINS_VERSION.tgz"
[ -s "$tgz" ] || curl -sSfL --max-time 300 -o "$tgz" "https://github.com/containernetworking/plugins/releases/download/$CNI_PLUGINS_VERSION/cni-plugins-linux-amd64-$CNI_PLUGINS_VERSION.tgz"
for n in ckne-control-plane ckne-worker; do docker exec -i "$n" tar -xz -C /opt/cni/bin < "$tgz"; done
kubectl apply -f "$(manifest "https://raw.githubusercontent.com/k8snetworkplumbingwg/multus-cni/$MULTUS_VERSION/deployments/multus-daemonset-thick.yml")" >/dev/null
kubectl set image ds/kube-multus-ds -n kube-system kube-multus="ghcr.io/k8snetworkplumbingwg/multus-cni:$MULTUS_VERSION-thick" >/dev/null
kubectl patch ds kube-multus-ds -n kube-system --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/resources/limits/memory","value":"300Mi"}]' >/dev/null
kubectl rollout status ds/kube-multus-ds -n kube-system --timeout=600s >/dev/null
# Inference extension
kubectl apply -f "$(manifest "https://github.com/kubernetes-sigs/gateway-api-inference-extension/releases/download/$GIE_VERSION/manifests.yaml")" >/dev/null
helm upgrade istiod "$(chart https://blob.istio.io/istio-release/charts istiod "$ISTIO_VERSION")" -n istio-system --kube-context kind-ckne --reuse-values \
  --set env.ENABLE_GATEWAY_API_INFERENCE_EXTENSION=true --set env.SUPPORT_GATEWAY_API_INFERENCE_EXTENSION=true \
  --set 'meshConfig.extensionProviders[0].name=jaeger' --set 'meshConfig.extensionProviders[0].opentelemetry.service=jaeger.observability.svc.cluster.local' --set 'meshConfig.extensionProviders[0].opentelemetry.port=4317' --wait >/dev/null
make_ns m1
make_ns m2
kubectl apply -n m2 -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: server}
spec:
  nodeName: ckne-worker
  terminationGracePeriodSeconds: 1
  containers: [{name: web, image: nginx:1.29-alpine}]
---
apiVersion: v1
kind: Pod
metadata: {name: client}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
make_ns m3; web m3 echo 2; client m3 caller
make_ns m4; web m4 api; client m4 caller
make_ns m5; web m5 red; web m5 blue; client m5 caller
kubectl patch svc red -n m5 --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":8088}]' >/dev/null
kubectl patch svc blue -n m5 -p '{"spec":{"internalTrafficPolicy":"Local"}}' >/dev/null
kubectl patch deploy blue -n m5 -p '{"spec":{"template":{"spec":{"nodeName":"ckne-control-plane","tolerations":[{"operator":"Exists"}]}}}}' >/dev/null
make_ns m6; web m6 shop 3
make_ns llm; client llm tester
# the endpoint picker only serves the pool it is told about, so name it what task 7 asks for
sed "s/--pool-name, models,/--pool-name, pool,/" "$ROOT/labs/advanced/01-llm-routing/models.yaml" | kubectl apply -n llm -f - >/dev/null
make_ns m8; web m8 ledger; client m8 teller; make_ns m8-out; client m8-out stranger
make_ns m9; kubectl label ns m9 istio.io/dataplane-mode=ambient --overwrite >/dev/null; web m9 api; client m9 buyer; client m9 intern
make_ns m10; web m10 db; client m10 app; client m10 other
# tracing
make_ns observability; make_ns trace
kubectl label ns trace istio.io/dataplane-mode=ambient --overwrite >/dev/null
sed "s/JAEGER_VERSION/$JAEGER_VERSION/" "$ROOT/labs/observability/02-tracing/apps.yaml" | kubectl apply -f - >/dev/null
# access logs: who keeps calling the secret service?
make_ns m12; kubectl label ns m12 istio.io/dataplane-mode=ambient --overwrite >/dev/null
web m12 secrets; for c in mailer indexer janitor; do client m12 $c; done
for n in m2 m3 m4 m8 m8-out m9 m10 m12 trace; do wait_ready $n; done
kubectl wait --for=condition=Ready pod/caller -n m5 --timeout=180s >/dev/null
kubectl rollout status deploy/model-server -n llm --timeout=600s >/dev/null
kubectl rollout status deploy/jaeger -n observability --timeout=600s >/dev/null
kubectl exec -n m12 indexer -- sh -c '(while true; do curl -s -m 2 -o /dev/null http://secrets; sleep 2; done) >/dev/null 2>&1 &'
ip=$(kubectl get pod server -n m2 -o jsonpath='{.status.podIP}'); echo "$ip" > "$STATE/server-ip"
docker exec ckne-control-plane ip route add blackhole "$ip/32"
