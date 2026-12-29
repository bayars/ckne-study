source "$ROOT/lib/apps.sh"
make_ns l7
web l7 store
client l7 reader
client l7 other
wait_ready l7
