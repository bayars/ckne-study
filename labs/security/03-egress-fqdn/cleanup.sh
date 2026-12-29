source "$ROOT/lib/ext.sh"
kubectl delete ccnp --all --ignore-not-found
dns_reset
ext_remove
