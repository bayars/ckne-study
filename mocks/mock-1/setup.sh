source "$ROOT/lib/apps.sh"; source "$ROOT/lib/gateway.sh"; source "$ROOT/lib/ext.sh"
lb_pool; cert_manager
partner=$(ext_host partner); audit=$(ext_host audit); echo "$audit" > "$STATE/audit-ip"
echo "$partner" > "$STATE/partner-ip"
dns_hosts "$partner api.partner.lab"
frr_router 64512 64513
pod() { kubectl apply -n "$1" -f - >/dev/null <<EOF
apiVersion: v1
kind: Pod
metadata: {name: $2, labels: {app: $2}}
spec:
  nodeName: ckne-control-plane
  tolerations: [{operator: Exists}]
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
}
# t1 packet drop inside the pod
make_ns t1; client t1 caller
kubectl apply -n t1 -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: stock, labels: {app: stock}}
spec:
  terminationGracePeriodSeconds: 1
  initContainers:
  - name: init
    image: nicolaka/netshoot
    command: [iptables, -A, INPUT, -p, tcp, --dport, "80", -j, DROP]
    securityContext: {capabilities: {add: [NET_ADMIN]}}
  containers: [{name: web, image: nginx:1.29-alpine}]
EOF
# t2 dns
make_ns t2; web t2 billing
kubectl apply -n t2 -f - >/dev/null <<'EOF'
apiVersion: v1
kind: Pod
metadata: {name: clerk, labels: {app: clerk}}
spec:
  dnsPolicy: Default
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
# t3 broken service
make_ns t3; web t3 pricing 2; client t3 caller
kubectl patch svc pricing -n t3 --type=merge -p '{"spec":{"selector":{"app":"price"},"ports":[{"name":"http","port":80,"targetPort":8000}]}}' >/dev/null
# t4..t7
make_ns t4; web t4 portal 2
make_ns t6; web t6 stable; web t6 beta; client t6 caller
make_ns t7; web t7 cart 3; client t7 caller
kubectl patch deploy cart -n t7 --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/port","value":8081}]' >/dev/null
# t8 egress, t9 bgp
make_ns t8; pod t8 ledger; make_ns t8-other; pod t8-other ledger
make_ns t9; web t9 site 2
# t10..t12 policies
make_ns t10-api; web t10-api api; make_ns t10-web; kubectl label ns t10-web team=web >/dev/null; client t10-web front; client t10-web debug; make_ns t10-x; client t10-x front
make_ns t11; web t11 docs; client t11 reader
make_ns t12; client t12 worker
# t13 tls
make_ns t13; web t13 secure; client t13 caller
# t14, t15 observability
make_ns t14; web t14 vault
for c in alpha bravo charlie; do client t14 $c; done
kubectl apply -f - >/dev/null <<'EOF'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: vault, namespace: t14}
spec:
  endpointSelector: {matchLabels: {app: vault}}
  ingress: [{fromEndpoints: [{matchLabels: {app: alpha}}, {matchLabels: {app: charlie}}]}]
EOF
for n in t1 t3 t6 t10-api t10-web t10-x t11 t12 t13 t14; do kubectl wait --for=condition=Ready pod --all -n $n --timeout=600s >/dev/null; done
for c in alpha bravo charlie; do kubectl exec -n t14 $c -- sh -c '(while true; do curl -s -m 1 -o /dev/null http://vault; sleep 3; done) >/dev/null 2>&1 &'; done
