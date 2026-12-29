source "$ROOT/lib/apps.sh"; source "$ROOT/lib/gateway.sh"; source "$ROOT/lib/ext.sh"
lb_pool; ext_host outsider >/dev/null
make_ns front; web front portal 2
wait_ready front
