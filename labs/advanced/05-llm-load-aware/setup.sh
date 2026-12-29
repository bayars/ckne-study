base="$ROOT/labs/advanced/01-llm-routing"
bash -e "$base/setup.sh"
bash -e "$base/solution.sh" >/dev/null
kubectl apply -n llm -f "$ROOT/labs/advanced/05-llm-load-aware/busy.yaml" >/dev/null
kubectl rollout status deploy/model-busy -n llm --timeout=600s >/dev/null
# a picker that ignores load
kubectl apply -n llm -f "$ROOT/labs/advanced/05-llm-load-aware/random.yaml" >/dev/null
kubectl rollout restart deploy/epp -n llm >/dev/null
kubectl wait --for=condition=Available deploy/epp -n llm --timeout=600s >/dev/null; sleep 15
