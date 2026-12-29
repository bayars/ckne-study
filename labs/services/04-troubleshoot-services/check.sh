source "$ROOT/lib/assert.sh"
for s in alpha beta gamma delta; do expect_ok "tester -> $s" is_code 200 broken tester http://$s; done
expect_ok "delta still runs on the control plane" bash -c '[ "$(kubectl get pod -n broken -l app=delta --field-selector status.phase=Running -o jsonpath={.items[0].spec.nodeName})" = ckne-control-plane ]'
finish
