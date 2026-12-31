# Study book and labs for the CKNE exam

Free, hands-on preparation for the [Certified Kubernetes Network Engineer (CKNE)](https://www.cncf.io/training/certification/ckne/) exam, runnable on one laptop:

- **[Study book (PDF)](CKNE-study-book.pdf)**: all five curriculum domains, with packet walkthroughs and output from real clusters
- **27 labs** with automatic PASS/FAIL checks, on throwaway kind clusters (Cilium, Istio ambient, Calico, Multus, Gateway API)
- **Two scored mock exams**
- [Coverage map](COVERAGE.md) from every curriculum bullet to a section and a lab

> **Unofficial.** Not affiliated with or endorsed by the CNCF or The Linux Foundation. Everything here is written from public documentation and the [public curriculum](https://github.com/cncf/curriculum); it contains no exam questions. Please do not send any: contributions that repeat or reconstruct exam content will be rejected.

## Start
Needs Docker, kind 0.33+, kubectl 1.37, Helm, jq.

```sh
./lab.sh list
./lab.sh up security/01      # creates the cluster if needed, prints the task
export KUBECONFIG=$PWD/.kubeconfig
./lab.sh check security/01   # PASS/FAIL per requirement
./lab.sh solve security/01   # apply the solution, then explain what changed, why, and how to avoid it
./lab.sh explain security/01 # read the explanation without applying anything
./lab.sh reset security/01
./lab.sh down                # delete the cluster and free the memory
```

A lab name can be shortened to any unique part. One lab is active at a time; `up` cleans up the previous one.
Switching between lab families rebuilds the cluster, which takes a few minutes while images download.

## Contents
- `booklets/` the study book: introduction, one chapter per exam domain, then appendices (troubleshooting playbook, YAML from memory, self-test, ztunnel tracing deep dive). `./booklets/build.sh` turns it into `CKNE-study-book.pdf` and one PDF per chapter in `pdf/` (needs pandoc 3.1.7+ and typst, in `bin/` or on PATH)
- `labs/` 27 labs: task, check, solution, explanation
- `mocks/` two 120-minute exams, scored, pass mark 67
- `STUDY-PLAN.md`, `RESOURCES.md`, `COVERAGE.md`

## Laptop notes
- Two-node clusters. Keep about 3 GB free (cluster mesh: 4 GB); `up` tells you if there is not enough.
- Stop other containers you do not need while studying.
- On kind nodes only, the runner sets `net.ipv4.conf.all.src_valid_mark=0`. With the value inherited
  from a host that has it on, Cilium's L7 and DNS proxy silently drop traffic. Your host is not changed.

- Charts and manifests are saved in `.cache/` after the first download.

## License
Copyright 2026 Safa Bayar. The whole project, text and code, is licensed under [Creative Commons Attribution 4.0 International (CC BY 4.0)](LICENSE): use and adapt it, including commercially, as long as you credit the source and say what you changed. Third-party software it downloads keeps its own license.

## Trademarks
Kubernetes, CNCF and CKNE are trademarks of The Linux Foundation, used here only to say what the material is about.

## Self-tests
`tests/runner.sh` (no cluster), `tests/coverage.sh`, `tests/lab-cycle.sh <lab>` (check fails, solve, passes, reset).
