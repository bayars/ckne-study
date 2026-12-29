kubectl delete ns finance legacy --ignore-not-found --timeout=90s
kubectl delete ippools.crd.projectcalico.org finance-pool --ignore-not-found
