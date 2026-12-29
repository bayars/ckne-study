# Packet-level troubleshooting (namespace `wire`)

Pod `client` (control plane) cannot reach `http://<server pod IP>` (worker). No NetworkPolicy
is involved. There is **more than one fault**, on the nodes themselves.

Get a shell with `docker exec -it ckne-control-plane bash` (or `ckne-worker`) and use
`ip route`, `ip route get`, `iptables -vnL`, `tcpdump`. For tcpdump inside a node:
`docker run --rm -it --net container:ckne-worker nicolaka/netshoot tcpdump -i any -nn port 80`

Fix only what is broken.
