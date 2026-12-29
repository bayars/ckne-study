set -e
kubectl apply -n m1 -f - <<'EOF'
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata: {name: storage}
spec:
  config: '{"cniVersion":"1.0.0","type":"bridge","bridge":"br-st","ipam":{"type":"host-local","subnet":"172.31.0.0/24"}}'
---
apiVersion: v1
kind: Pod
metadata: {name: agent, annotations: {k8s.v1.cni.cncf.io/networks: storage}}
spec: {terminationGracePeriodSeconds: 1, containers: [{name: c, image: "busybox:1.37", command: [sleep, infinity]}]}
EOF
kubectl wait --for=condition=Ready pod/agent -n m1 --timeout=150s
docker exec ckne-control-plane ip route del blackhole "$(cat "$STATE/server-ip")/32"
kubectl get cm kube-proxy -n kube-system -o yaml | sed 's/^\( *mode:\).*/\1 nftables/' | kubectl replace -f -
kubectl rollout restart ds/kube-proxy -n kube-system; kubectl rollout status ds/kube-proxy -n kube-system --timeout=150s
sed '/^ *kubernetes cluster.local/i\    log\n    rewrite name exact api.shop.example api.m4.svc.cluster.local' "$STATE/Corefile.orig" > "$STATE/Corefile.new"
kubectl create cm coredns -n kube-system --from-file=Corefile="$STATE/Corefile.new" --dry-run=client -o yaml | kubectl replace -f -
kubectl rollout restart deploy/coredns -n kube-system; kubectl rollout status deploy/coredns -n kube-system --timeout=150s
kubectl patch svc red -n m5 --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":80}]'
kubectl patch svc blue -n m5 -p '{"spec":{"internalTrafficPolicy":"Cluster"}}'
kubectl patch svc shop -n m6 -p '{"spec":{"trafficDistribution":"PreferSameZone"}}'
kubectl create pdb shop -n m6 --selector=app=shop --min-available=2
kubectl patch deploy shop -n m6 -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
kubectl apply -n llm -f - <<'EOF'
apiVersion: inference.networking.k8s.io/v1
kind: InferencePool
metadata: {name: pool}
spec:
  selector: {matchLabels: {app: model-server}}
  targetPorts: [{number: 8000}]
  endpointPickerRef: {name: epp, port: {number: 9002}}
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: ai, annotations: {networking.istio.io/service-type: ClusterIP}}
spec: {gatewayClassName: istio, listeners: [{name: http, port: 80, protocol: HTTP}]}
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: {name: completions}
spec:
  parentRefs: [{name: ai}]
  rules:
  - matches: [{path: {type: PathPrefix, value: /v1/completions}}]
    backendRefs: [{group: inference.networking.k8s.io, kind: InferencePool, name: pool}]
EOF
kubectl wait --for=condition=Programmed gateway/ai -n llm --timeout=240s
kubectl wait --for=condition=Available deploy/epp -n llm --timeout=600s  # not rollout status: it errors once the progress deadline has passed
kubectl label ns m8 istio.io/dataplane-mode=ambient --overwrite
kubectl apply -f - <<'EOF'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: {name: default, namespace: m8}
spec: {mtls: {mode: STRICT}}
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: {name: waypoint, namespace: m9, labels: {istio.io/waypoint-for: service}}
spec: {gatewayClassName: istio-waypoint, listeners: [{name: mesh, port: 15008, protocol: HBONE}]}
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: {name: api, namespace: m9}
spec:
  targetRefs: [{kind: Service, group: "", name: api}]
  action: ALLOW
  rules:
  - from: [{source: {principals: ["cluster.local/ns/m9/sa/buyer"]}}]
    to: [{operation: {methods: [GET]}}]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: db, namespace: m10}
spec:
  podSelector: {matchLabels: {app: db}}
  ingress: [{from: [{podSelector: {matchLabels: {app: app}}}], ports: [{port: 80}]}]
---
apiVersion: telemetry.istio.io/v1
kind: Telemetry
metadata: {name: tracing, namespace: istio-system}
spec: {tracing: [{providers: [{name: jaeger}], randomSamplingPercentage: 100}]}
EOF
kubectl label ns m9 istio.io/use-waypoint=waypoint --overwrite
kubectl label ns trace istio.io/use-waypoint=waypoint --overwrite
kubectl wait --for=condition=Programmed gateway/waypoint -n m9 --timeout=180s
kubectl create cm answer -n trace --from-literal=slow=inventory
kubectl create cm answer -n m12 --from-literal=caller=indexer
