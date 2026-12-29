source "$ROOT/lib/ext.sh"
kubectl delete ciliumbgpclusterconfig,ciliumbgppeerconfig,ciliumbgpadvertisement --all --ignore-not-found
kubectl delete ciliumloadbalancerippool lab-pool --ignore-not-found
ext_remove
