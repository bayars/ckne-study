# CKNE prep

Local, disposable labs for the Certified Kubernetes Network Engineer exam, plus booklets and mocks.

## Start
Needs Docker, kind 0.33+, kubectl 1.37, Helm, jq.

```sh
./lab.sh list
./lab.sh up security/01      # creates the cluster if needed, prints the task
export KUBECONFIG=$PWD/.kubeconfig
./lab.sh check security/01   # PASS/FAIL per requirement
./lab.sh solve security/01   # or read labs/security/01-netpol-broken/solution.sh
./lab.sh reset security/01
./lab.sh down                # delete the cluster and free the memory
```

A lab name can be shortened to any unique part. One lab is active at a time; `up` cleans up the previous one.
Switching between lab families rebuilds the cluster, which takes a few minutes while images download.

## Contents
- `booklets/` the study book: introduction, one chapter per exam domain, then appendices (troubleshooting playbook, YAML from memory, self-test, ztunnel tracing deep dive). `./booklets/build.sh` builds it as `CKNE-study-book.html`, `CKNE-study-book.pdf` and one PDF per chapter in `pdf/` (needs pandoc, and Chrome for the PDFs)
- `labs/` 27 labs: task, check, solution
- `mocks/` two 120-minute exams, scored, pass mark 67
- `STUDY-PLAN.md`, `RESOURCES.md`, `COVERAGE.md`

## Laptop notes
- Two-node clusters. Keep about 3 GB free (cluster mesh: 4 GB); `up` tells you if there is not enough.
- Stop other containers you do not need while studying.
- On kind nodes only, the runner sets `net.ipv4.conf.all.src_valid_mark=0`. With the value inherited
  from a host that has it on, Cilium's L7 and DNS proxy silently drop traffic. Your host is not changed.

- Charts and manifests are saved in `.cache/` after the first download.

## Self-tests
`tests/runner.sh` (no cluster), `tests/coverage.sh`, `tests/lab-cycle.sh <lab>` (check fails, solve, passes, reset).
