# HTTP-aware policy (namespace `l7`)

Restrict ingress to the `store` pods with one `CiliumNetworkPolicy` named `store-l7`:

- pod `reader` may send only `GET /public`
- every other method or path from `reader` gets HTTP 403
- pod `other` cannot connect at all

Use Hubble to see the verdicts:
`kubectl -n kube-system exec ds/cilium -- hubble observe -n l7 --protocol http`
