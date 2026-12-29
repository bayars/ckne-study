kubectl patch svc alpha -n broken -p '{"spec":{"selector":{"app":"alpha"}}}'
kubectl patch svc beta -n broken --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":80}]'
kubectl patch deploy gamma -n broken --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/port","value":80}]'
kubectl patch svc delta -n broken -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'
kubectl rollout status deploy/gamma -n broken --timeout=120s
