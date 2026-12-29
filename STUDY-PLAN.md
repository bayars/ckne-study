# Study plan

About 30 hours. Ordered by exam weight and by what CKA/CKS did not teach you.
Each block: skim the booklet section (10 min), do the lab against the clock, then read `solution.sh`.

| Block | Hours | What | Why here |
|---|---|---|---|
| 1 | 2 | `services/06-gateway-httproute`, `security/05-gateway-tls` | Gateway API appears across domains and its own docs site is not allowed in the exam |
| 2 | 4 | Security: `01`, `02`, `03`, `04` | 25%; Cilium policy and encryption |
| 3 | 3 | Security: `06`, `07` (Istio ambient) | New since CKS |
| 4 | 5 | Services: `01` to `05`, `07` | 25%; quick for a CKA holder |
| 5 | 5 | Advanced: `01` and `05` LLM, `02` BGP | New material |
| 6 | 3 | Advanced: `03` egress, `04` cluster mesh | New material |
| 7 | 3 | Observability: `01` to `03` | PromQL, Jaeger, Hubble |
| 8 | 2 | Core: `01` to `05` | 15%; Calico IPAM and Multus are the new parts |
| 9 | 2 | `mocks/mock-1`, then redo every task you lost | |
| 10 | 2 | `mocks/mock-2`, then redo every task you lost | |
| 11 | - | Killer.sh session 1, a week or more before the exam; session 2 a few days before | |

Ready to book when: both mocks are 80 or more inside 100 minutes, and you can redo the Gateway, policy
and Cilium labs without reading solutions.

## Reading
- Before block 1: skim `booklets/07-yaml-from-memory.md`; retype one block a day.
- Keep `booklets/06-troubleshooting-playbook.md` open during labs.
- After each domain: the matching questions in `booklets/08-self-test.md`.

## Redo drill (last week)
Run one lab a day from memory, with only the allowed docs open:
`services/06`, `security/01`, `security/07`, `advanced/03`, `services/03`.

## Exam day habits
- Tasks run on hosts you `ssh` into; `exit` before the next task. `sudo -i` for root. `k` alias is set.
- Use `Ctrl+Alt+W`, not `Ctrl+W`. Copy/paste in the terminal: `Ctrl+Shift+C` / `V`.
- 15 to 20 tasks in 120 minutes: about 6 to 8 minutes each. Flag long ones and return.
- Back up any ConfigMap or manifest before editing (CoreDNS, kube-proxy, Cilium).
- Verify every task with a real request, not only `kubectl get`.
