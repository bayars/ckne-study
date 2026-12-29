# Four Services, four faults (namespace `broken`)

`tester` (scheduled on the worker) must get HTTP 200 from `alpha`, `beta`, `gamma` and `delta`.
Fix the cause of each. Do not create new Services or Deployments, and do not move `delta`.
