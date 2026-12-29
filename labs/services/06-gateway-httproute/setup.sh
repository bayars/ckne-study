source "$ROOT/lib/apps.sh"; source "$ROOT/lib/gateway.sh"
lb_pool
make_ns infra; make_ns app
web app v1; web app v2; client app tester
wait_ready app
