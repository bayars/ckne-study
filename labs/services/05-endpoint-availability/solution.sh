kubectl patch deploy shop -n ha --type=strategic -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}},"template":{"spec":{"terminationGracePeriodSeconds":20,"containers":[{"name":"web","readinessProbe":{"httpGet":{"path":"/","port":80},"periodSeconds":2},"lifecycle":{"preStop":{"sleep":{"seconds":8}}}}]}}}}'
kubectl rollout status deploy/shop -n ha --timeout=150s
kubectl create pdb shop -n ha --selector=app=shop --min-available=2
kubectl patch svc shop -n ha -p '{"spec":{"trafficDistribution":"PreferSameZone"}}'
