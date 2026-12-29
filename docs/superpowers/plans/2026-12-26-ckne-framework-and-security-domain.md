# CKNE Lab Framework + Network Security Domain Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A working local lab runner plus seven verified labs and a short booklet for Network Security and Policy (25%).

**Architecture:** Bash runner (`./lab.sh`) over a two-node kind cluster with Cilium. Each lab is a directory with the same four files, and is proven by failing its check before the solution and passing after it.

**Tech Stack:** bash, kind, kubectl, Helm, Cilium, Gateway API, cert-manager, Istio ambient.

**Spec:** `docs/superpowers/specs/2026-12-26-ckne-prep-design.md`

**Scope (extended 2026-12-26 by the user):** all five domains, study plan, two mock exams, resource list; all on the laptop with kind. Tasks 10-16 below.

## Global Constraints

- Laptop: 8 CPUs, 15 GB RAM, little free; one lab cluster at a time; 1 control plane + 1 worker.
- Tools go in `./bin` (kind v0.33.0, kubectl matching the node image). Do not replace system binaries.
- Node image `kindest/node:v1.37.0`, pinned by digest. Confirm the exam's version on the Linux Foundation page first.
- Other versions live in `versions.env`: Cilium 1.20.6, Gateway API the release Cilium 1.20 documents as supported (not necessarily the newest), cert-manager v1.22.0, Istio latest stable that supports v1.37.
- Cluster name `ckne`, kubeconfig `./.kubeconfig`. Never touch `~/.kube/config`.
- Never stop or delete containers the lab runner did not create (containerlab and other containers are running).
- All tasks are original. Nothing copied from simulators or dumps.
- Skip CKA/CKS basics.
- The directory is not a git repo: `git init` in Task 1, commit per task.

## Review Focus

- Not enough free RAM: `up` refuses with a message naming the need, the available amount, and the biggest running containers.
- A deny check passing because the pod or DNS is broken: every deny assertion is paired with an allow assertion from the same client.
- Previous lab's objects or CNI settings left over: `up` for a new lab resets lab namespaces and recreates the cluster if the profile differs.
- `kubectl` hitting the wrong cluster: the runner always exports `KUBECONFIG=./.kubeconfig`.
- `check` run before pods are ready: checks wait for rollout and retry with a time limit before failing.

---

### Task 1: Lab runner and base cluster profile

**Files:**
- Create: `lab.sh`, `lib/cluster.sh`, `lib/assert.sh`, `profiles/cilium.sh`, `profiles/kind.yaml`, `versions.env`, `scripts/get-tools.sh`, `tests/runner.sh`, `.gitignore`, `README.md`

**Interfaces:**
- Produces: `./lab.sh list|up <lab>|check <lab>|solve <lab>|reset <lab>|down`; lab dir `labs/<domain>/<nn-name>/` with `lab.env` (`PROFILE`, `NEED_MB`, `MINUTES`), `setup.sh`, `task.md`, `check.sh`, `solution.sh`.
- `lib/assert.sh`: `expect_ok "<desc>" cmd...`, `expect_fail "<desc>" cmd...`, `http_code <ns> <pod> <url>`, `wait_ready <ns>`, `finish` (prints score, exit 0 only if all passed).
- `lib/cluster.sh`: `ensure_cluster <profile> <need_mb>`, `delete_cluster`.
- Lab namespaces carry label `ckne-lab=true`; reset deletes by that label.

- [ ] **Step 1: Write `tests/runner.sh`** asserting: `list` prints every lab dir; `up no-such-lab` exits 2; `CKNE_AVAIL_MB=100 ./lab.sh up <lab>` exits 3 and prints "need"; `expect_fail` counts a succeeding command as a failure; `finish` exits 1 after any failure.
- [ ] **Step 2: Run `bash tests/runner.sh`.** Expected: FAIL (`lab.sh` missing).
- [ ] **Step 3: Implement** `scripts/get-tools.sh` (checksum-verified downloads into `bin/`), `lib/`, `lab.sh`, and the `cilium` profile (default CNI and kube-proxy disabled, Gateway API CRDs, Cilium with `kubeProxyReplacement=true`, Gateway API enabled).
- [ ] **Step 4: Run `bash tests/runner.sh`.** Expected: PASS.
- [ ] **Step 5: Bring the profile up,** confirm both nodes Ready and `cilium-dbg status` OK, record the measured memory (`docker stats --no-stream`) in `README.md`. If it does not fit, stop and report before trying k3d.
- [ ] **Step 6: Commit.**

### Tasks 2-8: Labs under `labs/security/`

Each task creates one lab directory with the five files from Task 1 and follows the same cycle:

- [ ] Write `check.sh` and `setup.sh`.
- [ ] Run `./lab.sh up <lab> && ./lab.sh check <lab>`. Expected: FAIL.
- [ ] Write `solution.sh` and `task.md` (scenario, constraints, time target, no hints).
- [ ] Run `./lab.sh solve <lab> && ./lab.sh check <lab>`. Expected: PASS.
- [ ] Run `./lab.sh reset <lab>`, then repeat `up` and `check`. Expected: FAIL again.
- [ ] Commit.

| Task | Lab | Scenario | `check.sh` must prove |
|---|---|---|---|
| 2 | `01-netpol-broken` | Three-tier app with default deny; policies broken (DNS egress, AND/OR selector, wrong port) | web→api 200, api→db open, web→db blocked, DNS resolves |
| 3 | `02-cilium-l7` | Allow only `GET /public` from one client; diagnose with Hubble | GET /public 200, POST 403, GET /admin 403, other client blocked |
| 4 | `03-egress-fqdn` | Egress allowed only to one FQDN (served by an in-lab host, no internet dependency) plus a clusterwide deny | allowed name 200, other name blocked, policy is clusterwide |
| 5 | `04-encryption-wireguard` | Turn on pod and node encryption | `cilium-dbg encrypt status` shows WireGuard on both nodes, node encryption on, cross-node tcpdump shows no plaintext marker |
| 6 | `05-gateway-tls` | cert-manager CA issues the Gateway certificate; fix a broken `certificateRefs` / ReferenceGrant | listener Programmed, curl with lab CA returns 200, SAN matches host |
| 7 | `06-mtls-authn` | Istio ambient: enforce STRICT mTLS for a namespace | in-mesh client 200, out-of-mesh client refused |
| 8 | `07-authz` | Authorization by ServiceAccount identity and HTTP method (waypoint) | allowed SA GET 200, same SA DELETE 403, other SA 403 |

Tasks 7-8 use a second profile, `profiles/istio.sh` (kind default CNI plus Istio ambient), created in Task 7 and memory-measured like Task 1. Task 5 needs a kind profile variant with Cilium encryption set at setup time.

### Task 9: Booklet

**Files:**
- Create: `booklets/04-network-security.md`
- Modify: `README.md`

- [ ] **Step 1: Write the booklet** (about 4-6 pages): one section per curriculum bullet with beyond-CKS points, commands, failure symptoms and causes, allowed official doc pages (check the exam's allowed-resources page), and links to the labs. Include IPsec vs WireGuard.
- [ ] **Step 2: Verify** every command in the booklet against a running lab cluster and every link with `curl -sfIL`. Expected: all succeed.
- [ ] **Step 3: Add quickstart to `README.md`** and run `./lab.sh down`. Expected: `bin/kind get clusters` empty.
- [ ] **Step 4: Commit.**

### Tasks 10-13: Remaining domain labs (same cycle and five files as Tasks 2-8)

| Task | Directory | Labs |
|---|---|---|
| 10 | `labs/services/` | l4-services, kube-proxy-vs-ebpf, coredns, service-troubleshooting, endpoint-availability, gateway-httproute |
| 11 | `labs/advanced/` | llm-routing (Gateway API Inference Extension, fake model server), bgp-routes (Cilium BGP + FRR container), egress-gateway, cluster-mesh (two single-node clusters) |
| 12 | `labs/core/` | install-cni, pod-ipam, linux-tools, pod-connectivity, multus |
| 13 | `labs/observability/` | hubble-metrics, tracing, audit-logs |

### Task 14: Booklets `booklets/01..05-*.md`, same content rules as Task 9
### Task 15: Two mock exams
`mocks/mock-1`, `mocks/mock-2`: `lab.env` with MINUTES=120, weighted tasks matching domain weights, `check.sh` prints score against 67%. Same fail-then-pass proof.
### Task 16: `STUDY-PLAN.md`, `RESOURCES.md`, `COVERAGE.md` (22 bullets -> booklet section + lab; `tests/coverage.sh` fails on any unmapped bullet)
