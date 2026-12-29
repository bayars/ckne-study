router=$(cat "$STATE/router-ip")
kubectl label svc site-lb -n bgp advertise=bgp --overwrite
kubectl apply -f - <<EOF
apiVersion: cilium.io/v2
kind: CiliumBGPClusterConfig
metadata: {name: lab}
spec:
  bgpInstances:
  - name: main
    localASN: 65001
    peers:
    - {name: router, peerASN: 65000, peerAddress: "$router", peerConfigRef: {name: lab}}
---
apiVersion: cilium.io/v2
kind: CiliumBGPPeerConfig
metadata: {name: lab}
spec:
  families:
  - {afi: ipv4, safi: unicast, advertisements: {matchLabels: {advertise: bgp}}}
---
apiVersion: cilium.io/v2
kind: CiliumBGPAdvertisement
metadata: {name: lab, labels: {advertise: bgp}}
spec:
  advertisements:
  - {advertisementType: PodCIDR}
  - advertisementType: Service
    service: {addresses: [LoadBalancerIP]}
    selector: {matchLabels: {advertise: bgp}}
EOF
