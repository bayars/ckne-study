set -e
# 1: the pod's own netfilter drops tcp/80. Recreate without the init container.
kubectl get pod stock -n t1 -o json | jq 'del(.spec.initContainers, .status, .spec.nodeName)' | kubectl replace --force -f -
kubectl wait --for=condition=Ready pod/stock -n t1 --timeout=120s
# 2
kubectl get pod clerk -n t2 -o yaml | sed 's/dnsPolicy: Default/dnsPolicy: ClusterFirst/' | kubectl replace --force -f -
# 3
kubectl patch svc pricing -n t3 --type=merge -p '{"spec":{"selector":{"app":"pricing"},"ports":[{"name":"http","port":80,"targetPort":80}]}}'
# 4
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata: {name: portal-ext, namespace: t4}
spec:
  type: NodePort
  externalTrafficPolicy: Local
  selector: {app: portal}
  ports: [{port: 80, nodePort: 30080}]
EOF
# 5: add a line to the existing hosts block
kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' | sed '/fallthrough$/i\      10.55.0.5 metrics.corp.internal' > "$STATE/Corefile.mock"
kubectl create cm coredns -n kube-system --from-file=Corefile="$STATE/Corefile.mock" --dry-run=client -o yaml | kubectl replace -f -
kubectl rollout restart deploy/coredns -n kube-system; kubectl rollout status deploy/coredns -n kube-system --timeout=120s
# 6, 13
kubectl apply -f - <<'EOF'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: gw, namespace: t6}
spec: {gatewayClassName: cilium, listeners: [{name: http, port: 80, protocol: HTTP}]}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: r, namespace: t6}
spec:
  parentRefs: [{name: gw}]
  rules:
  - matches: [{headers: [{name: x-env, value: beta}]}]
    filters: [{type: ResponseHeaderModifier, responseHeaderModifier: {add: [{name: x-served-by, value: gw}]}}]
    backendRefs: [{name: beta, port: 80}]
  - filters: [{type: ResponseHeaderModifier, responseHeaderModifier: {add: [{name: x-served-by, value: gw}]}}]
    backendRefs: [{name: stable, port: 80}]
---
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: {name: selfsigned, namespace: t13}
spec: {selfSigned: {}}
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: secure-tls, namespace: t13}
spec: {secretName: secure-tls, dnsNames: [secure.lab.test], issuerRef: {name: selfsigned}}
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: tls-gw, namespace: t13}
spec:
  gatewayClassName: cilium
  listeners: [{name: https, port: 443, protocol: HTTPS, hostname: secure.lab.test, tls: {certificateRefs: [{name: secure-tls}]}}]
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: r, namespace: t13}
spec: {parentRefs: [{name: tls-gw}], rules: [{backendRefs: [{name: secure, port: 80}]}]}
EOF
# 7
kubectl patch deploy cart -n t7 --type=json -p '[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/port","value":80}]'
kubectl create pdb cart -n t7 --selector=app=cart --max-unavailable=1
# 8, 9, 10, 11, 12
kubectl label node ckne-worker egress=yes --overwrite
kubectl expose deploy site -n t9 --name=site-lb --port=80 --type=LoadBalancer
kubectl label svc site-lb -n t9 bgp=yes
kubectl apply -f - <<EOF
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata: {name: t8}
spec:
  selectors: [{podSelector: {matchLabels: {io.kubernetes.pod.namespace: t8}}}]
  destinationCIDRs: ["$(cat "$STATE/audit-ip")/32"]
  egressGateway: {nodeSelector: {matchLabels: {egress: "yes"}}, interface: eth0}
---
apiVersion: cilium.io/v2
kind: CiliumBGPClusterConfig
metadata: {name: m}
spec:
  bgpInstances:
  - name: m
    localASN: 64513
    peers: [{name: r, peerASN: 64512, peerAddress: "$(cat "$STATE/router-ip")", peerConfigRef: {name: m}}]
---
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata: {name: m}
spec: {families: [{afi: ipv4, safi: unicast, advertisements: {matchLabels: {adv: m}}}]}
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata: {name: m, labels: {adv: m}}
spec:
  advertisements: [{advertisementType: Service, service: {addresses: [LoadBalancerIP]}, selector: {matchLabels: {bgp: "yes"}}}]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: api, namespace: t10-api}
spec:
  podSelector: {matchLabels: {app: api}}
  ingress:
  - from: [{namespaceSelector: {matchLabels: {team: web}}, podSelector: {matchLabels: {app: front}}}]
    ports: [{port: 80}]
---
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: docs, namespace: t11}
spec:
  endpointSelector: {matchLabels: {app: docs}}
  ingress:
  - fromEndpoints: [{matchLabels: {app: reader}}]
    toPorts: [{ports: [{port: "80", protocol: TCP}], rules: {http: [{method: GET, path: /manual}]}}]
---
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: {name: egress, namespace: t12}
spec:
  endpointSelector: {}
  egress:
  - toEndpoints: [{matchLabels: {k8s:io.kubernetes.pod.namespace: kube-system, k8s-app: kube-dns}}]
    toPorts: [{ports: [{port: "53", protocol: ANY}], rules: {dns: [{matchPattern: "*"}]}}]
  - toFQDNs: [{matchName: api.partner.lab}]
    toPorts: [{ports: [{port: "80", protocol: TCP}]}]
EOF
# 14, 15
kubectl create cm answer -n t14 --from-literal=denied=bravo
helm upgrade cilium "$(chart https://helm.cilium.io cilium "$CILIUM_VERSION")" -n kube-system --kube-context kind-ckne --reuse-values --set hubble.metrics.enabled='{drop,flow}' >/dev/null
kubectl -n kube-system rollout restart ds/cilium; kubectl -n kube-system rollout status ds/cilium --timeout=300s
