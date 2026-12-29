source "$ROOT/lib/assert.sh"
cfg() { kubectl get cm epp-config -n llm -o jsonpath='{.data.default-plugins\.yaml}'; }
# only what schedulingProfiles references actually scores (comments and bare declarations do not)
scores() { cfg | sed 's/#.*//' | sed -n '/^schedulingProfiles:/,$p' | grep -qE "pluginRef: *\"?$1\"?([ ,}]|$)"; }
spread() {
  kubectl exec -n llm tester -- sh -c 'for i in $(seq 30); do curl -s -o /dev/null -D - -m 8 http://inference-istio/v1/completions -H "content-type: application/json" -d "{\"model\":\"reviews-1\",\"prompt\":\"q$i-$RANDOM\",\"max_tokens\":3}" | grep -i "^x-inference-pod:"; done' > "$STATE/spread.txt"
  [ "$(grep -c model- "$STATE/spread.txt")" -eq 30 ] && ! grep -q model-busy "$STATE/spread.txt"
}
pool() { [ "$(kubectl get inferencepool models -n llm -o jsonpath='{.spec.selector.matchLabels}')" = '{"app":"model-server"}' ] && [ "$(kubectl get deploy model-busy -n llm -o jsonpath='{.status.readyReplicas}')" = 1 ]; }
expect_ok "busy replica still in the pool" pool
expect_ok "picker scores queue depth" scores queue-scorer
expect_ok "picker scores KV-cache use" scores kv-cache-utilization-scorer
RETRY=2
expect_ok "30 of 30 requests avoid the busy replica" spread
echo "        served by: $(sed -E 's/.*: //; s/-[a-z0-9]+-[a-z0-9]+\r?$//' "$STATE/spread.txt" | sort | uniq -c | tr '\n' ' ')"
finish
