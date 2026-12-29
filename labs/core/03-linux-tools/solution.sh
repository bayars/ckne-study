ip=$(cat "$STATE/server-ip")
docker exec ckne-control-plane ip route del blackhole "$ip/32"
docker exec ckne-worker iptables -D FORWARD -d "$ip" -p tcp --dport 80 -j DROP
