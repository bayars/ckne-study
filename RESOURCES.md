# Resources

## Official (checked 2026-12-27)
- Curriculum: https://github.com/cncf/curriculum/blob/main/CKNE_Curriculum.pdf
- Exam page: https://training.linuxfoundation.org/certification/certified-kubernetes-network-engineer-ckne/
- Instructions (environment, tool list, Kubernetes version v1.37): https://docs.linuxfoundation.org/tc-docs/certification/important-instructions-ckne
- FAQ (2 hours, 67% to pass, two simulator sessions, one retake): https://docs.linuxfoundation.org/tc-docs/certification/frequently-asked-questions-ckne
- Allowed resources: https://docs.linuxfoundation.org/tc-docs/certification/certification-resources-allowed

**Open during the exam:** kubernetes.io/docs, kubernetes.io/blog, docs.cilium.io, istio.io/latest/docs, plus links in each task's Quick Reference box. Practise finding things there.

**Tools the exam may use:** Istio, Cilium, Envoy, Gateway API, Hubble, Prometheus, Helm, Jaeger, cert-manager.

## Community labs and notes
Third-party; not tested by me. Use them for extra repetitions, and trust official docs when they disagree.
- https://github.com/devilzzz-lab/ckne-labs : 34 Killercoda scenarios (runs in the browser, no laptop load)
- https://github.com/skmahe1077/ckne-exam-lab : 40 labs and 3 mocks, needs AWS EC2
- https://github.com/DevOpsDerek/kubestronaut : graded exercises and quiz, local kind
- https://github.com/techiescamp/ckne-learning-path : study notes and command cheatsheet
- https://github.com/Kyle-Law/ckne-study-group : study group notes

Avoid anything that claims to reproduce real exam or simulator questions. It breaks the exam agreement and can void your certificate.

## Background reading
- Gateway API: https://gateway-api.sigs.k8s.io/ (study only; not open in the exam)
- Inference Extension: https://gateway-api-inference-extension.sigs.k8s.io/
- Multus: https://github.com/k8snetworkplumbingwg/multus-cni/blob/master/docs/how-to-use.md
- Calico IPAM: https://docs.tigera.io/calico/latest/networking/ipam/
- Cilium Star Wars demo (L3/L4/L7 policy): https://docs.cilium.io/en/stable/gettingstarted/demo/

## Reading by topic
Pages marked (exam) are inside the allowed documentation.

### Core and CNI
- Cluster networking (exam): https://kubernetes.io/docs/concepts/cluster-administration/networking/
- Network plugins (exam): https://kubernetes.io/docs/concepts/extend-kubernetes/compute-storage-net/network-plugins/
- Debugging running pods (exam): https://kubernetes.io/docs/tasks/debug/debug-application/debug-running-pod/
- Cilium IPAM (exam): https://docs.cilium.io/en/stable/network/concepts/ipam/
- CNI specification: https://www.cni.dev/docs/spec/

### Services and DNS
- Virtual IPs and service proxies (exam): https://kubernetes.io/docs/reference/networking/virtual-ips/
- DNS for Services and Pods (exam): https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/
- Customizing DNS (exam): https://kubernetes.io/docs/tasks/administer-cluster/dns-custom-nameservers/
- Pod termination (exam): https://kubernetes.io/docs/concepts/workloads/pods/pod-lifecycle/#pod-termination
- kube-proxy replacement (exam): https://docs.cilium.io/en/stable/network/kubernetes/kubeproxy-free/
- CoreDNS plugins: https://coredns.io/plugins/

### Advanced traffic
- BGP control plane (exam): https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane/
- Egress gateway (exam): https://docs.cilium.io/en/stable/network/egress-gateway/egress-gateway/
- Cluster Mesh (exam): https://docs.cilium.io/en/stable/network/clustermesh/
- Inference Extension with Istio (exam): https://istio.io/latest/docs/tasks/traffic-management/ingress/gateway-api-inference-extension/

### Security
- Network policies (exam): https://kubernetes.io/docs/concepts/services-networking/network-policies/
- Cilium policy language (exam): https://docs.cilium.io/en/stable/security/policy/
- WireGuard (exam): https://docs.cilium.io/en/stable/security/network/encryption-wireguard/
- IPsec (exam): https://docs.cilium.io/en/stable/security/network/encryption-ipsec/
- Ambient architecture (exam): https://istio.io/latest/docs/ambient/architecture/
- cert-manager with Gateway API: https://cert-manager.io/docs/usage/gateway/

### Observability
- Hubble metrics (exam): https://docs.cilium.io/en/stable/observability/metrics/
- Telemetry API (exam): https://istio.io/latest/docs/tasks/observability/telemetry/
- Distributed tracing (exam): https://istio.io/latest/docs/tasks/observability/distributed-tracing/overview/
- PromQL basics: https://prometheus.io/docs/prometheus/latest/querying/basics/
