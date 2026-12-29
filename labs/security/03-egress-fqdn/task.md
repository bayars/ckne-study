# Egress control by domain name

Two hosts outside the cluster: `api.partner.lab` and `legacy.partner.lab`.

1. Pods in `billing` may reach only `api.partner.lab` on TCP 80, plus cluster DNS.
   Use a `CiliumNetworkPolicy` that matches the **domain name**, not an IP.
2. No pod in any namespace may reach the IP of `legacy.partner.lab`. Use one
   cluster-wide deny policy. Other egress from other namespaces must keep working.
