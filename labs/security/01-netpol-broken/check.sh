source "$ROOT/lib/assert.sh"
from() { kubectl exec -n shop deploy/"$1" -- wget -qO- -T 3 "http://$2" ; }
dns() { kubectl exec -n shop deploy/"$1" -- timeout 4 nslookup -type=a api.shop.svc.cluster.local. ; }
expect_ok   "default-deny still present" kubectl get netpol default-deny -n shop
expect_ok   "web resolves DNS" dns web
expect_ok   "web -> api" from web api
expect_ok   "api -> db" from api db
expect_fail "web -> db blocked" from web db
expect_fail "tester -> api blocked" kubectl exec -n shop tester -- curl -sf -m 3 http://api
finish
