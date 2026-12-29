# TLS on a Gateway (namespaces `edge` and `certs`)

`https://shop.lab.test` should be served by Gateway `edge/web` with a certificate
signed by the CA in `certs` (Issuer `lab-ca`). It is not working.

Fix it so that:
- the listener is Programmed and the route is accepted
- the certificate is valid for `shop.lab.test` and chains to the lab CA
- the TLS secret stays in namespace `certs`
