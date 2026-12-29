# Gateway API routing

Create Gateway `infra/main` (class `cilium`, HTTP on port 80) that accepts routes from
namespace `app`, and HTTPRoutes in `app` for host `app.lab.test`:

- `/` splits traffic 80/20 between `v1` and `v2`
- header `x-canary: true` always goes to `v2`
- `/old/...` answers 301 to `/new/...`
- `/api/...` reaches `v1` with the `/api` prefix removed, and gets response header `x-route: api`
