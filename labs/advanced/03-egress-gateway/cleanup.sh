source "$ROOT/lib/ext.sh"
kubectl delete ciliumegressgatewaypolicy --all --ignore-not-found
kubectl label node ckne-worker egress-node- >/dev/null 2>&1
ext_remove
