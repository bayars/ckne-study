# CKNE mock exam 1 — 120 minutes, 100 points, pass mark 67

`export KUBECONFIG=$PWD/.kubeconfig`. Namespace tN belongs to task N.
Allowed docs: kubernetes.io/docs and /blog, docs.cilium.io, istio.io/latest/docs.
Start a timer now. Check once, at the end.

1. (8) `t1`: pod `caller` cannot reach `http://<IP of pod stock>`. Find where packets are dropped and fix it.
   Pod `stock` must keep its name, label and image.
2. (7) `t2`: pod `clerk` must be able to call `http://billing`. You may recreate `clerk`.
3. (5) `t3`: Service `pricing` does not answer. Fix it.
4. (5) `t4`: expose Deployment `portal` as a NodePort Service `portal-ext` on node port `30080`,
   preserving the client source IP.
5. (5) Make `metrics.corp.internal` resolve to `10.55.0.5` inside the cluster. Existing DNS records must keep working.
6. (7) `t6`: Gateway `gw` (class `cilium`, HTTP 80). Requests to `http://<gateway>/` go to `stable`;
   requests with header `x-env: beta` go to `beta`. Add response header `x-served-by: gw` to all.
7. (3) `t7`: Service `cart` has no endpoints. Fix it, and allow at most one `cart` pod to be voluntarily
   disrupted at a time (PodDisruptionBudget).
8. (8) `t8`: traffic from namespace `t8` to the audit server (IP in `.state/audit-ip`) must leave through
   node `ckne-worker`. Namespace `t8-other` must be unaffected.
9. (12) `t9`: peer the cluster (ASN 64513) with router `.state/router-ip` (ASN 64512). Expose Deployment
   `site` as LoadBalancer Service `site-lb` and advertise its IP. An IP pool exists. Do not advertise pod CIDRs.
10. (7) `t10-api`: only pods labelled `app=front` in namespaces labelled `team=web` may reach `api` on TCP 80.
11. (6) `t11`: pod `reader` may only `GET /manual` on `docs`; anything else from it gets 403.
12. (6) `t12`: pods may reach only `api.partner.lab` port 80 and cluster DNS.
13. (6) `t13`: serve `secure` over HTTPS at `secure.lab.test` through Gateway `tls-gw` (class `cilium`).
    Create a self-signed `Issuer` and a `Certificate` that writes secret `secure-tls`.
14. (8) `t14`: one pod is being refused by `vault`. Record its name:
    `kubectl create cm answer -n t14 --from-literal=denied=<pod>`
15. (7) Enable Hubble `drop` and `flow` metrics on Cilium without losing existing settings.
