source "$ROOT/lib/assert.sh"
addr() { kubectl exec -n nfv "$1" -- ip -4 -o addr show net1 2>/dev/null | awk '{print $4}' | cut -d/ -f1; }
has() { [[ $(addr "$1") == 192.168.50.* ]]; }
ping_net1() { local d; d=$(addr sink); [ -n "$d" ] && kubectl exec -n nfv gen -- ping -c 2 -W 2 -I net1 "$d"; }
expect_ok "NetworkAttachmentDefinition data-net exists" kubectl get net-attach-def data-net -n nfv
expect_ok "gen has net1 in 192.168.50.0/24" has gen
expect_ok "sink has net1 in 192.168.50.0/24" has sink
expect_ok "gen pings sink over net1" ping_net1
expect_ok "bridge br-data exists on ckne-worker" docker exec ckne-worker ip link show br-data
expect_ok "both pods run on ckne-worker" bash -c '[ "$(kubectl get pod gen sink -n nfv -o jsonpath={.items[*].spec.nodeName})" = "ckne-worker ckne-worker" ]'
finish
