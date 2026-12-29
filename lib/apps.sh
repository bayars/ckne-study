# Small demo workloads shared by setup.sh scripts.
source "$ROOT/lib/assert.sh"   # for wait_ready
make_ns() { kubectl create ns "$1" --dry-run=client -o yaml | kubectl apply -f - >/dev/null; kubectl label ns "$1" ckne-lab=true --overwrite >/dev/null; }
# web <ns> <name> [replicas]: nginx answering 200 "<name> <pod>" on port 80, any path or method.
web() {
  kubectl apply -n "$1" -f - >/dev/null <<EOF
apiVersion: v1
kind: ConfigMap
metadata: {name: $2-conf}
data:
  default.conf: |
    server { listen 80; location / { return 200 "$2 \$hostname\n"; } }
---
apiVersion: v1
kind: ServiceAccount
metadata: {name: $2}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: $2}
spec:
  replicas: ${3:-1}
  selector: {matchLabels: {app: $2}}
  template:
    metadata: {labels: {app: $2}}
    spec:
      serviceAccountName: $2
      terminationGracePeriodSeconds: 1
      containers:
      - name: web
        image: nginx:1.29-alpine
        ports: [{containerPort: 80, name: http}]
        readinessProbe: {httpGet: {path: /, port: 80}, periodSeconds: 2}
        volumeMounts: [{name: conf, mountPath: /etc/nginx/conf.d}]
      volumes: [{name: conf, configMap: {name: $2-conf}}]
---
apiVersion: v1
kind: Service
metadata: {name: $2}
spec:
  selector: {app: $2}
  ports: [{name: http, port: 80, targetPort: 80}]
EOF
}
# client <ns> <name>: long-running curl pod (also has nslookup, nc) with label app=<name>.
client() {
  kubectl apply -n "$1" -f - >/dev/null <<EOF
apiVersion: v1
kind: ServiceAccount
metadata: {name: $2}
---
apiVersion: v1
kind: Pod
metadata: {name: $2, labels: {app: $2}}
spec:
  serviceAccountName: $2
  terminationGracePeriodSeconds: 1
  containers: [{name: curl, image: curlimages/curl:8.17.0, command: [sleep, infinity]}]
EOF
}
