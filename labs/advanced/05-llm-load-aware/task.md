# Load-aware LLM routing (namespace `llm`)

The gateway and InferencePool work, but users complain about slow answers. One replica
(`model-busy`) has a long queue and a nearly full KV cache, and still gets requests.

1. Measure it. Each response says who served it (header `x-inference-pod`):
   `kubectl exec -n llm tester -- curl -si http://inference-istio/v1/completions -H 'content-type: application/json' -d '{"model":"reviews-1","prompt":"hi","max_tokens":3}'`
2. Compare the replicas' own metrics: `curl http://<pod IP>:8000/metrics | grep -E 'waiting|running|kv_cache'`
3. Fix the Endpoint Picker (ConfigMap `epp-config`) so it scores pods by **queue depth** and
   **KV-cache use**. Restart the picker afterwards.
4. The busy replica must stay deployed and in the pool.

Valid plugin types include `queue-scorer`, `kv-cache-utilization-scorer`, `prefix-cache-scorer`.
