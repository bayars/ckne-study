# Advertise cluster routes with BGP

An FRR router (`ckne-ext-router`, ASN 65000) on the node network accepts peers from ASN 65001.
Its IP was printed above (also in `.state/router-ip`).

- Peer every node with the router using Cilium's BGP control plane.
- Advertise each node's pod CIDR.
- Advertise the LoadBalancer IP of Service `bgp/site-lb` (only Services labelled `advertise=bgp`).

Inspect: `docker exec ckne-ext-router vtysh -c 'show bgp summary' -c 'show ip route'`
