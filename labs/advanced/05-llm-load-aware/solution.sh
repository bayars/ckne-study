set -e
sed -n '/^apiVersion: v1$/,/^---$/p' "$ROOT/labs/advanced/01-llm-routing/models.yaml" | sed '$d' | kubectl apply -n llm -f -
kubectl rollout restart deploy/epp -n llm
kubectl wait --for=condition=Available deploy/epp -n llm --timeout=600s
sleep 15
