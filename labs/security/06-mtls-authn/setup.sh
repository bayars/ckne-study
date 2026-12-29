source "$ROOT/lib/apps.sh"
make_ns bank; make_ns outside
web bank ledger; client bank teller; client outside stranger
wait_ready bank; wait_ready outside
