# Faults: wrong secret name, no ReferenceGrant for the cross-namespace secret, wrong SAN.
kubectl patch certificate shop -n certs --type=merge -p '{"spec":{"dnsNames":["shop.lab.test"]}}'
kubectl patch gateway web -n edge --type=json -p '[{"op":"replace","path":"/spec/listeners/0/tls/certificateRefs/0/name","value":"shop-tls"}]'
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1beta1
kind: ReferenceGrant
metadata: {name: edge-gateway-tls, namespace: certs}
spec:
  from: [{group: gateway.networking.k8s.io, kind: Gateway, namespace: edge}]
  to: [{group: "", kind: Secret, name: shop-tls}]
EOF
