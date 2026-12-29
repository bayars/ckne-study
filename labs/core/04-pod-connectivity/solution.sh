kubectl patch svc kube-dns -n kube-system --type=merge -p '{"spec":{"selector":{"k8s-app":"kube-dns"}}}'
kubectl patch cm orders-conf -n apps -p '{"data":{"default.conf":"server { listen 80; location / { return 200 \"orders\\n\"; } }\n"}}'
kubectl rollout restart deploy/orders -n apps; kubectl rollout status deploy/orders -n apps --timeout=120s
kubectl get pod shopper -n apps -o yaml | sed 's/dnsPolicy: Default/dnsPolicy: ClusterFirst/' | kubectl replace --force -f -
kubectl wait --for=condition=Ready pod/shopper -n apps --timeout=120s
