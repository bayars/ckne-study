source "$ROOT/lib/assert.sh"
gw() { kubectl get gateway main -n infra -o jsonpath='{.status.addresses[0].value}'; }
c() { kubectl exec -n app tester -- curl -s -m 4 -H 'Host: app.lab.test' "$@"; }
split() { local o n; o=$(kubectl exec -n app tester -- sh -c "for i in \$(seq 200); do curl -s -m 2 -H 'Host: app.lab.test' http://$(gw)/; done"); n=$(grep -c '^v2' <<<"$o"); [ "$(wc -l <<<"$o")" -eq 200 ] && [ "$n" -ge 20 ] && [ "$n" -le 62 ]; }
canary() { local i; for i in 1 2 3 4 5 6 7 8; do c -H 'x-canary: true' "http://$(gw)/" | grep -q '^v2' || return 1; done; }
redirect() { c -o /dev/null -w '%{http_code} %{redirect_url}' "http://$(gw)/old/x" | grep -q '^301 http://app.lab.test.*/new/x'; }
header() { c -D - "http://$(gw)/api/x" | grep -qi '^x-route: api'; }
rewrite() { local m=p$RANDOM; c "http://$(gw)/api/$m" >/dev/null; sleep 1; kubectl logs -n app deploy/v1 --since=20s | grep -q "GET /$m "; }
expect_ok "Gateway has an address" bash -c '[ -n "$(kubectl get gateway main -n infra -o jsonpath={.status.addresses[0].value})" ]'
expect_ok "80/20 split" split
expect_ok "canary header goes to v2" canary
expect_ok "/old redirects 301 to /new" redirect
expect_ok "/api adds response header" header
expect_ok "/api prefix stripped before v1" rewrite
finish
