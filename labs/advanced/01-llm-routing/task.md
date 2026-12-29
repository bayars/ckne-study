# Route LLM traffic with the Inference Extension (namespace `llm`)

Model server pods (`app=model-server`, port 8000) and an Endpoint Picker (Service `epp`,
port 9002) are running. Istio is the gateway implementation.

- Create InferencePool `models` for the model servers, using the `epp` endpoint picker.
- Create Gateway `llm/inference` (class `istio`, HTTP 80) (annotate it `networking.istio.io/service-type: ClusterIP`) and an HTTPRoute that sends
  `/v1/completions` to the pool, with a 300s request timeout for long generations.

Test from pod `tester` (the Gateway Service is `inference-istio`):
`curl http://inference-istio/v1/completions -H 'content-type: application/json' -d '{"model":"reviews-1","prompt":"hi","max_tokens":10}'`
