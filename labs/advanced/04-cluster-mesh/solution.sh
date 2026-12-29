set -e
for c in east west; do cilium clustermesh enable --context kind-ckne-$c --service-type NodePort; done
for c in east west; do cilium clustermesh status --context kind-ckne-$c --wait --wait-duration 4m; done
cilium clustermesh connect --context kind-ckne-east --destination-context kind-ckne-west
cilium clustermesh status --context kind-ckne-east --wait --wait-duration 4m
for c in east west; do kubectl --context kind-ckne-$c annotate svc echo -n global service.cilium.io/global=true --overwrite; done
