## What solve changed, and why

There are three separate faults. Each one hides behind the previous one.

**Change 1:** the `kube-dns` Service selector, `k8s-app: coredns` back to `k8s-app: kube-dns`.
**Why:** CoreDNS pods are labelled `k8s-app=kube-dns`. A selector that matches nothing gives a Service with no
endpoints, so every name lookup in the cluster failed, not only shopper's.
**Find it:** `kubectl get endpointslice -n kube-system -l kubernetes.io/service-name=kube-dns` lists no addresses.
**Avoid it:** after editing a Service, look at its EndpointSlice. Copy selectors from
`kubectl get pod --show-labels` instead of guessing from the Deployment's name.

**Change 2:** nginx in `orders` listens on `80` instead of `127.0.0.1:80`, then a rollout restart.
**Why:** loopback is reachable only from inside the same pod. Other pods got "connection refused".
The restart is needed because nginx reads its config only at start.
**Find it:** `curl <orders pod IP>` is refused; `ss -lnt` inside the pod shows `127.0.0.1:80`.
**Avoid it:** bind to `0.0.0.0`, and give the container a readiness probe. This lab removed the probe,
so a pod nobody could reach was still reported Ready. An HTTP probe would have stopped the rollout.

**Change 3:** `shopper` recreated with `dnsPolicy: ClusterFirst` instead of `Default`.
**Why:** despite its name, `Default` means "use the node's resolver", which knows nothing about `orders`.
`dnsPolicy` cannot be changed on a running pod, hence `kubectl replace --force` (delete and create).
**Find it:** `cat /etc/resolv.conf` in the pod does not show the `kube-dns` IP.
**Avoid it:** leave `dnsPolicy` out. For `hostNetwork` pods use `ClusterFirstWithHostNet`.

**The method:** test in layers and stop at the first failure: pod IP, then Service IP, then name.
