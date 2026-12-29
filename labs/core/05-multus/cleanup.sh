for n in ckne-control-plane ckne-worker; do docker exec "$n" iptables -t nat -D POSTROUTING -s 192.168.50.0/24 -d 192.168.50.0/24 -j ACCEPT 2>/dev/null; done; true
