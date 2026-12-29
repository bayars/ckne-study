ip=$(cat "$STATE/server-ip" 2>/dev/null) || exit 0
docker exec ckne-control-plane ip route del blackhole "$ip/32" 2>/dev/null
docker exec ckne-worker iptables -D FORWARD -d "$ip" -p tcp --dport 80 -j DROP 2>/dev/null
true
