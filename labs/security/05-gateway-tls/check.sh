source "$ROOT/lib/assert.sh"
programmed() { [ "$(kubectl get gateway web -n edge -o jsonpath='{.status.listeners[0].conditions[?(@.type=="Programmed")].status}')" = True ]; }
resolved() { [ "$(kubectl get gateway web -n edge -o jsonpath='{.status.listeners[0].conditions[?(@.type=="ResolvedRefs")].status}')" = True ]; }
tls_ok() {
  local ip; ip=$(kubectl get gateway web -n edge -o jsonpath='{.status.addresses[0].value}')
  [ -n "$ip" ] || return 1
  kubectl get secret lab-ca -n certs -o jsonpath='{.data.tls\.crt}' | base64 -d | kubectl exec -i -n edge tester -- sh -c 'cat > /tmp/ca.crt'
  [ "$(kubectl exec -n edge tester -- curl -s -o /dev/null -w '%{http_code}' -m 4 --cacert /tmp/ca.crt --resolve shop.lab.test:443:"$ip" https://shop.lab.test/)" = 200 ]
}
expect_ok "listener references resolve" resolved
expect_ok "listener Programmed" programmed
expect_ok "HTTPS 200, verified against the lab CA" tls_ok
expect_ok "TLS secret stays in certs" bash -c '[ "$(kubectl get gateway web -n edge -o jsonpath="{.spec.listeners[0].tls.certificateRefs[0].namespace}")" = certs ]'
finish
