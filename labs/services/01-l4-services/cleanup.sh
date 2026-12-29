source "$ROOT/lib/ext.sh"
kubectl delete ciliuml2announcementpolicy --all --ignore-not-found
kubectl delete ciliumloadbalancerippool lab-pool --ignore-not-found
ext_remove
