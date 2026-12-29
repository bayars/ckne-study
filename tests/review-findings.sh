#!/usr/bin/env bash
# Regression tests for checks: apply a wrong or an alternative-but-correct answer on a real
# cluster and assert what the check says. usage: review-findings.sh [name...]
cd "$(dirname "$0")/.."; export KUBECONFIG=$PWD/.kubeconfig
log=.superpowers/logs/review.log
up() { ./lab.sh down >/dev/null 2>&1; ./lab.sh up "$1" >>$log 2>&1 && ./lab.sh solve "$1" >>$log 2>&1 || { echo "BROKEN $1: up/solve failed"; return 1; }; }
want() { local exp=$1 lab=$2 desc=$3 line out; out=$(./lab.sh check "$lab" 2>&1); echo "$out" >>$log
  if grep -qF "  $exp  $desc" <<<"$out"; then echo "ok   $lab: $exp '$desc'"; else echo "BAD  $lab: wanted $exp '$desc'"; fi; }
mode() { kubectl get cm kube-proxy -n kube-system -o yaml | sed "s/^\( *mode:\).*/\1 $1/" | kubectl replace -f - >/dev/null; }

t_egress_world() { up security/03 || return
  kubectl patch cnp partner-only -n billing --type=json -p '[{"op":"add","path":"/spec/egress/-","value":{"toEntities":["world"]}}]' >/dev/null
  want FAIL security/03-egress-fqdn "billing -> any other external host blocked"; }
t_affinity() { up services/01 || return
  kubectl patch svc portal -n front -p '{"spec":{"sessionAffinity":"None"}}' >/dev/null
  want FAIL services/01-l4-services "session affinity: one pod"; }
t_metrics() { up observability/01 || return
  helm upgrade cilium cilium --repo https://helm.cilium.io --version "$(. ./versions.env; echo $CILIUM_VERSION)" -n kube-system --kube-context kind-ckne --reuse-values --set hubble.metrics.enabled='{drop:sourceContext=pod;destinationContext=pod}' >/dev/null
  kubectl -n kube-system rollout restart ds/cilium >/dev/null; kubectl -n kube-system rollout status ds/cilium --timeout=600s >/dev/null; sleep 30
  want FAIL observability/01-hubble-metrics "DNS, TCP and flow metrics enabled too"; }
t_nat() { up core/02 || return
  kubectl patch ippools.crd.projectcalico.org finance-pool --type=merge -p '{"spec":{"natOutgoing":false}}' >/dev/null
  want FAIL core/02-pod-ipam "finance-pool is 10.245.0.0/24, /28 blocks, VXLAN, NAT outgoing"; }
t_vxlan() { up core/01 || return
  kubectl patch ippools.crd.projectcalico.org default-ipv4-ippool --type=merge -p '{"spec":{"vxlanMode":"CrossSubnet"}}' >/dev/null
  want FAIL core/01-install-cni "IP pool is 10.244.0.0/16 with VXLAN"; }
t_quoted() { up services/02 || return
  mode '"nftables"'; want PASS services/02-kube-proxy "kube-proxy configured for nftables"; }
t_pdb() { up services/05 || return
  kubectl delete pdb shop -n ha >/dev/null; kubectl create pdb shop -n ha --selector=app=shop --max-unavailable=1 >/dev/null
  want PASS services/05-endpoint-availability "PodDisruptionBudget keeps 2 available"
  kubectl delete pdb shop -n ha >/dev/null; kubectl create pdb shop -n ha --selector=app=nothing --min-available=2 >/dev/null
  want FAIL services/05-endpoint-availability "PodDisruptionBudget keeps 2 available"; }
t_mock1() { up mocks/mock-1 || return
  kubectl delete pdb cart -n t7 >/dev/null; kubectl create pdb cart -n t7 --selector=app=cart --min-available=2 >/dev/null
  want PASS mocks/mock-1 "PDB allows one disruption"
  kubectl patch svc portal-ext -n t4 -p '{"spec":{"selector":{"app":"wrong"}}}' >/dev/null
  want FAIL mocks/mock-1 "node port 30080 serves portal, source IP kept"; }
t_mock2() { up mocks/mock-2 || return
  kubectl get cm coredns -n kube-system -o jsonpath='{.data.Corefile}' | sed 's/^\( *\)log$/\1log ./' > .state/Corefile.alt
  kubectl create cm coredns -n kube-system --from-file=Corefile=.state/Corefile.alt --dry-run=client -o yaml | kubectl replace -f - >/dev/null
  kubectl rollout restart deploy/coredns -n kube-system >/dev/null; kubectl rollout status deploy/coredns -n kube-system --timeout=300s >/dev/null
  kubectl delete pdb shop -n m6 >/dev/null; kubectl create pdb shop -n m6 --selector=app=shop --max-unavailable=1 >/dev/null
  want PASS mocks/mock-2 "queries are logged"
  want PASS mocks/mock-2 "PDB keeps 2 available"; }

t_scorer() { up advanced/05 || return
  kubectl get cm epp-config -n llm -o jsonpath='{.data.default-plugins\.yaml}' | grep -v 'pluginRef: kv-cache-utilization-scorer' > .state/epp.yaml
  kubectl create cm epp-config -n llm --from-file=default-plugins.yaml=.state/epp.yaml --dry-run=client -o yaml | kubectl replace -f - >/dev/null
  want FAIL advanced/05-llm-load-aware "picker scores KV-cache use"
  kubectl patch inferencepool models -n llm --type=merge -p '{"spec":{"selector":{"matchLabels":{"pod-template-hash":"nope"}}}}' >/dev/null
  want FAIL advanced/05-llm-load-aware "busy replica still in the pool"; }
t_leftover() { up services/07 || return
  docker exec ckne-worker iptables -N KUBE-FORWARD
  want FAIL services/07-replace-kube-proxy "no kube-proxy rules left on the nodes"
  docker exec ckne-worker iptables -X KUBE-FORWARD
  kubectl create cm kube-proxy -n kube-system --from-literal=x=y >/dev/null
  want FAIL services/07-replace-kube-proxy "kube-proxy DaemonSet and ConfigMap removed"; }
t_etp() { up services/01 || return
  kubectl patch svc portal -n front -p '{"spec":{"externalTrafficPolicy":"Local"}}' >/dev/null
  want FAIL services/01-l4-services "L2-announced Service uses externalTrafficPolicy Cluster"; }

: >>$log
for n in ${@:-egress_world affinity metrics nat vxlan quoted pdb mock1 mock2}; do t_$n; done
./lab.sh down >/dev/null 2>&1; echo ALL-DONE
