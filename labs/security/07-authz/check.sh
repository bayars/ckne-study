source "$ROOT/lib/assert.sh"
u=http://api
expect_ok "a waypoint is programmed" bash -c 'kubectl get gateway -n orders -o jsonpath="{.items[?(@.spec.gatewayClassName==\"istio-waypoint\")].status.conditions[?(@.type==\"Programmed\")].status}" | grep -q True'
expect_ok "buyer GET is 200"    is_code 200 orders buyer $u
expect_ok "buyer DELETE is 403" is_code 403 orders buyer $u -X DELETE
expect_ok "auditor GET is 403"  is_code 403 orders auditor $u
finish
