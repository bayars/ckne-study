bank=$(cat "$STATE/bank-ip")
kubectl label node ckne-worker egress-node=true --overwrite
kubectl apply -f - <<EOF
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata: {name: payments-to-bank}
spec:
  selectors:
  - podSelector: {matchLabels: {io.kubernetes.pod.namespace: payments}}
  destinationCIDRs: ["$bank/32"]
  egressGateway:
    nodeSelector: {matchLabels: {egress-node: "true"}}
    interface: eth0
EOF
