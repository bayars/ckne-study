# Encrypt traffic between nodes (namespace `vault`)

Pod `client` (control-plane) sends plain HTTP to pod `server` (worker).

1. First prove the problem: capture on the worker and find the request in clear text.
   `docker run --rm --net container:ckne-worker nicolaka/netshoot tcpdump -i eth0 -A -nn`
2. Enable Cilium WireGuard encryption for **pod** and **node** traffic (Helm release
   `cilium` in `kube-system`; keep the existing values).
3. Confirm with `cilium-dbg encrypt status` and capture again.
