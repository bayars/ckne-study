sed -e '/^ *kubernetes cluster.local/i\    log\n    rewrite name exact api.legacy.local api.dnslab.svc.cluster.local\n    hosts {\n      10.99.0.10 db.corp.test\n      fallthrough\n    }' "$STATE/Corefile.orig" > "$STATE/Corefile.new"
kubectl create cm coredns -n kube-system --from-file=Corefile="$STATE/Corefile.new" --dry-run=client -o yaml | kubectl replace -f -
kubectl rollout restart deploy/coredns -n kube-system
kubectl rollout status deploy/coredns -n kube-system --timeout=120s
