source "$ROOT/lib/apps.sh"
make_ns ha; client ha tester
web ha shop 3
# a slow starter with no readiness probe: every rollout drops requests
kubectl patch deploy shop -n ha --type=json -p '[
 {"op":"remove","path":"/spec/template/spec/containers/0/readinessProbe"},
 {"op":"add","path":"/spec/template/spec/containers/0/command","value":["sh","-c","sleep 8; exec nginx -g \"daemon off;\""]},
 {"op":"add","path":"/spec/strategy","value":{"type":"RollingUpdate","rollingUpdate":{"maxUnavailable":"100%","maxSurge":0}}}]' >/dev/null
kubectl rollout status deploy/shop -n ha --timeout=120s; sleep 10
