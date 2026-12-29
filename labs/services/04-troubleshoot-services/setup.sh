source "$ROOT/lib/apps.sh"
make_ns broken; client broken tester
web broken alpha; web broken beta; web broken gamma 2; web broken delta
kubectl patch svc alpha -n broken -p '{"spec":{"selector":{"app":"alfa"}}}'
kubectl patch svc beta -n broken --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
kubectl patch deploy gamma -n broken --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/port","value":81}]' >/dev/null
kubectl patch deploy delta -n broken -p '{"spec":{"template":{"spec":{"nodeName":"ckne-control-plane","tolerations":[{"operator":"Exists"}]}}}}' >/dev/null
kubectl patch svc delta -n broken -p '{"spec":{"internalTrafficPolicy":"Local"}}'
kubectl wait --for=condition=Ready pod/tester -n broken --timeout=120s >/dev/null
