kubectl get cm kube-proxy -n kube-system -o yaml | sed 's/^\( *mode:\).*/\1 iptables/' | kubectl replace -f - >/dev/null
kubectl rollout restart ds/kube-proxy -n kube-system >/dev/null && kubectl rollout status ds/kube-proxy -n kube-system --timeout=120s
