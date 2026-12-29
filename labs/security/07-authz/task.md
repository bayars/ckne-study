# Authorization by identity and method (namespace `orders`, Istio ambient)

For Service `api`:
- ServiceAccount `buyer` may send `GET`; any other method gets 403
- ServiceAccount `auditor` gets 403 for everything

HTTP rules need a waypoint proxy. Deploy one for the namespace and attach the
policy to the `api` Service.
