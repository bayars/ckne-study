source "$ROOT/lib/apps.sh"
kubectl apply -f "$(manifest "https://github.com/kubernetes-sigs/gateway-api-inference-extension/releases/download/$GIE_VERSION/manifests.yaml")" >/dev/null
helm upgrade istiod "$(chart https://blob.istio.io/istio-release/charts istiod "$ISTIO_VERSION")" -n istio-system --kube-context kind-ckne \
  --reuse-values --set env.ENABLE_GATEWAY_API_INFERENCE_EXTENSION=true --set env.SUPPORT_GATEWAY_API_INFERENCE_EXTENSION=true --wait >/dev/null
make_ns llm; client llm tester
kubectl apply -n llm -f "$ROOT/labs/advanced/01-llm-routing/models.yaml" >/dev/null
kubectl rollout status deploy/model-server -n llm --timeout=600s >/dev/null
kubectl wait --for=condition=Ready pod/tester -n llm --timeout=600s >/dev/null
