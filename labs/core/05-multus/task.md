# Multi-interface pods with Multus (namespace `nfv`)

Multus and the standard CNI plugins are installed.

1. Create NetworkAttachmentDefinition `data-net`: `bridge` plugin, bridge name `br-data`,
   `host-local` IPAM in `192.168.50.0/24`.
2. Run pods `gen` and `sink` (image `busybox:1.37`, `sleep infinity`), both on node
   `ckne-worker`, each with a second interface named `net1` on that network.
3. `gen` must be able to ping `sink` over `net1`.
