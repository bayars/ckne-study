_set() { kubectl get cm kube-proxy -n kube-system -o yaml | sed "s/^\( *mode:\).*/\1 $1/" | kubectl replace -f - >/dev/null; kubectl rollout restart ds/kube-proxy -n kube-system; kubectl rollout status ds/kube-proxy -n kube-system --timeout=120s; }
_set nftables
kubectl create cm answer -n kp --from-literal=backends=3
kubectl scale deploy echo -n kp --replicas=5
kubectl rollout status deploy/echo -n kp --timeout=120s
