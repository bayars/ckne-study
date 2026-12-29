source "$ROOT/lib/apps.sh"
make_ns observability; make_ns trace
kubectl label ns trace istio.io/dataplane-mode=ambient --overwrite >/dev/null
sed "s/JAEGER_VERSION/$JAEGER_VERSION/" "$ROOT/labs/observability/02-tracing/apps.yaml" | kubectl apply -f - >/dev/null
kubectl rollout status deploy/jaeger -n observability --timeout=600s >/dev/null
helm upgrade istiod "$(chart https://blob.istio.io/istio-release/charts istiod "$ISTIO_VERSION")" -n istio-system --kube-context kind-ckne --reuse-values \
  --set 'meshConfig.extensionProviders[0].name=jaeger' --set 'meshConfig.extensionProviders[0].opentelemetry.service=jaeger.observability.svc.cluster.local' --set 'meshConfig.extensionProviders[0].opentelemetry.port=4317' --wait >/dev/null
wait_ready trace
kubectl wait --for=condition=Programmed gateway/waypoint -n trace --timeout=180s >/dev/null
