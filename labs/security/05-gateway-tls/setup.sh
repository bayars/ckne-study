source "$ROOT/lib/apps.sh"; source "$ROOT/lib/gateway.sh"
lb_pool; cert_manager
make_ns certs; make_ns edge
web edge shop; client edge tester
kubectl apply -f - <<'EOF'
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: {name: selfsigned, namespace: certs}
spec: {selfSigned: {}}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: lab-ca, namespace: certs}
spec:
  isCA: true
  commonName: lab-ca
  secretName: lab-ca
  issuerRef: {name: selfsigned}
---
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: {name: lab-ca, namespace: certs}
spec: {ca: {secretName: lab-ca}}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: shop, namespace: certs}
spec:
  secretName: shop-tls
  dnsNames: [shop.example.test]
  issuerRef: {name: lab-ca}
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: web, namespace: edge}
spec:
  gatewayClassName: cilium
  listeners:
  - name: https
    port: 443
    protocol: HTTPS
    hostname: shop.lab.test
    tls:
      certificateRefs: [{name: shop-cert, namespace: certs}]
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: shop, namespace: edge}
spec:
  parentRefs: [{name: web}]
  hostnames: [shop.lab.test]
  rules: [{backendRefs: [{name: shop, port: 80}]}]
EOF
wait_ready edge
