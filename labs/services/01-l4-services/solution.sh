kubectl patch svc portal -n front -p '{"spec":{"type":"LoadBalancer","sessionAffinity":"ClientIP"}}'
kubectl apply -f - <<'EOF'
apiVersion: v1
kind: Service
metadata: {name: portal-direct, namespace: front}
spec:
  type: NodePort
  externalTrafficPolicy: Local
  selector: {app: portal}
  ports: [{port: 80}]
---
apiVersion: cilium.io/v2alpha1
kind: CiliumL2AnnouncementPolicy
metadata: {name: lab-l2}
spec:
  loadBalancerIPs: true
  interfaces: [^eth0$]
  nodeSelector:
    matchExpressions: [{key: node-role.kubernetes.io/control-plane, operator: DoesNotExist}]
---
apiVersion: v1
kind: Service
metadata: {name: portal-headless, namespace: front}
spec:
  clusterIP: None
  selector: {app: portal}
  ports: [{port: 80}]
EOF
