# Customise CoreDNS

1. `db.corp.test` must resolve to `10.99.0.10`.
2. `api.legacy.local` must resolve to the same address as Service `dnslab/api`,
   and the answer must be under the name the client asked for.
3. Log every DNS query to the CoreDNS pod logs.
Cluster DNS must keep working.
