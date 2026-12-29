# Curriculum coverage

Source: https://github.com/cncf/curriculum/blob/main/CKNE_Curriculum.pdf. Checked by `tests/coverage.sh`.

## Core Infrastructure and CNI (15%)

| Curriculum bullet | Booklet section | Main lab |
|---|---|---|
| Installing and configuring CNI plugins | 01-core-cni.md#Installing and configuring CNI plugins | `core/01-install-cni` |
| Managing IPAM and Pod CIDR allocation | 01-core-cni.md#IPAM and pod CIDR allocation | `core/02-pod-ipam` |
| Using Linux tools (iptables, ip, tcpdump) for packet-level issues | 01-core-cni.md#Linux tools for packet-level issues | `core/03-linux-tools` |
| Troubleshooting pod connectivity (DNS, pod-to-pod) | 01-core-cni.md#Troubleshooting pod connectivity | `core/04-pod-connectivity` |
| Configuring multi-interface pods | 01-core-cni.md#Multi-interface pods | `core/05-multus` |

## Service Networking and DNS (25%)

| Curriculum bullet | Booklet section | Main lab |
|---|---|---|
| Configuring L4 Services | 02-services-dns.md#L4 Services | `services/01-l4-services` |
| Understanding kube-proxy and CNI alternatives | 02-services-dns.md#kube-proxy and CNI alternatives | `services/02-kube-proxy` |
| Customizing CoreDNS for Services | 02-services-dns.md#Customizing CoreDNS | `services/03-coredns` |
| Troubleshooting Service network traffic | 02-services-dns.md#Troubleshooting Service traffic | `services/04-troubleshoot-services` |
| Configuring pod endpoint availability | 02-services-dns.md#Pod endpoint availability | `services/05-endpoint-availability` |
| Managing traffic with the Gateway API (Gateway, HTTPRoutes) | 02-services-dns.md#Gateway API | `services/06-gateway-httproute` |

## Advanced Traffic Management (20%)

| Curriculum bullet | Booklet section | Main lab |
|---|---|---|
| Optimizing LLM traffic | 03-advanced-traffic.md#LLM traffic (Gateway API Inference Extension) | `advanced/01-llm-routing` |
| Implementing routing to expose cluster networks | 03-advanced-traffic.md#Routing that exposes cluster networks | `advanced/02-bgp-routes` |
| Configuring egress gateways for cluster exit traffic | 03-advanced-traffic.md#Egress gateways | `advanced/03-egress-gateway` |
| Implementing cross-cluster service discovery and load balancing | 03-advanced-traffic.md#Cross-cluster discovery and load balancing | `advanced/04-cluster-mesh` |

## Network Security and Policy (25%)

| Curriculum bullet | Booklet section | Main lab |
|---|---|---|
| Securing traffic with network policies | 04-network-security.md#Network policies | `security/01-netpol-broken` |
| Implementing node and pod level encryption | 04-network-security.md#Node and pod level encryption | `security/04-encryption-wireguard` |
| Managing TLS certificates for Gateway API | 04-network-security.md#TLS certificates for Gateway API | `security/05-gateway-tls` |
| Implementing pod-level authentication and authorization | 04-network-security.md#Pod-level authentication and authorization | `security/07-authz` |

## Observability (15%)

| Curriculum bullet | Booklet section | Main lab |
|---|---|---|
| Analyzing network health using metrics | 05-observability.md#Network health from metrics | `observability/01-hubble-metrics` |
| Troubleshooting end-to-end network performance with tracing | 05-observability.md#End-to-end performance with tracing | `observability/02-tracing` |
| Auditing traffic with logs | 05-observability.md#Auditing traffic with logs | `observability/03-audit-logs` |

Extra labs: `services/07-replace-kube-proxy` (CNI alternatives), `advanced/05-llm-load-aware` (LLM traffic), `security/02-cilium-l7` and `security/03-egress-fqdn` (network policies), `security/06-mtls-authn` (authentication).
