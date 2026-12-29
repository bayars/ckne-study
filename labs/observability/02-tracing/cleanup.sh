kubectl delete telemetry --all -A --ignore-not-found
kubectl delete ns observability --ignore-not-found --timeout=90s
