# Broken three-tier app (namespace `shop`)

`web` calls `api`, `api` calls `db`, all on port 80. A default-deny policy is in place
and someone's allow policies do not work.

Make these true by editing the NetworkPolicies:

- every pod in `shop` can resolve DNS
- `web` can reach `http://api`
- `api` can reach `http://db`
- `web` cannot reach `db`
- `tester` cannot reach `api`

Do not delete `default-deny` and do not change pods or Services.
