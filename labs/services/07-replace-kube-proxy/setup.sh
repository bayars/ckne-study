source "$ROOT/lib/apps.sh"
make_ns kpr; web kpr shop 3; client kpr tester
kubectl expose deploy shop -n kpr --name=shop-np --type=NodePort --port=80 >/dev/null
wait_ready kpr
