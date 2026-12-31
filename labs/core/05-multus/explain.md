## What solve changed, and why

**Change 1:** created NetworkAttachmentDefinition `data-net` (`bridge` plugin, `br-data`, `host-local`, `192.168.50.0/24`).
**Why:** it is the CNI configuration Multus runs for the extra interface.

**Change 2:** created `gen` and `sink` with the annotation `k8s.v1.cni.cncf.io/networks: data-net`, both on `ckne-worker`.
**Why:** the annotation is read at pod creation and adds `net1`. A `bridge` exists only inside one node,
so pods on different nodes could not reach each other on it.

**Avoid mistakes**
- Put the definition in the pods' namespace, or reference it as `namespace/name`.
- Adding the annotation to a running pod does nothing; recreate it.
- Verify with the `k8s.v1.cni.cncf.io/network-status` annotation or `ip addr` in the pod.
- `spec.config` is JSON in a string: a typo there shows up only as a pod event.
- Do not expect Services or NetworkPolicy to work on `net1`.
