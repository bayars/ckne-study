# CKNE prep material: design

## Intent
Pass CKNE on the first attempt. The exam is a 2-hour hands-on test.
The learner has passed CKA and CKS, so skip what those already cover.

Curriculum: https://github.com/cncf/curriculum/blob/main/CKNE_Curriculum.pdf
(Core Infrastructure and CNI 15%, Advanced Traffic 20%, Network Security 25%,
Service Networking and DNS 25%, Observability 15%)

## Goals
- Practical labs first: setup script, task, check script (pass/fail), solution.
  Include deliberately broken scenarios for troubleshooting.
- Short booklets per domain: deltas beyond CKA/CKS, commands, failure modes,
  which official docs to know.
- Study plan ordered by exam weight and likely weak spots (no exam date yet).
- Two timed 2-hour mock exams with automatic scoring.
- Vetted list of outside resources.

## Non-goals
- A course for other people. Kubernetes basics. Exhaustive coverage of minor topics.

## Anti-goals
- Content copied from simulators or exam dumps.
- Labs that were never actually run.
- Labs the laptop cannot run.

## Constraints
- Laptop: 8 CPUs, 15 GB RAM, about 1.6 GB free at design time, 99 GB disk free.
- Installed: Docker, kind, kubectl, Helm. No k3s, k3d, cilium CLI.
- One lab cluster at a time, except cross-cluster labs.

## Approaches
1. **kind, small and disposable (picked, builder's call).** Already installed,
   default CNI can be disabled so CNI install is itself a lab, multi-node works.
   Costs more RAM than k3s.
2. **k3s/k3d.** Lighter, but bundles flannel, Traefik and ServiceLB that must be
   switched off, and differs more from a kubeadm-style exam cluster.
3. **Cloud VMs.** No local limits, but costs money and needs an account.

The learner allowed any lightweight option. Switch a lab to k3d only if a
measured kind run does not fit.

## How
- Default cluster: 1 control plane + 1 worker. Add nodes only where a lab needs it.
- Every cluster profile has a measured memory figure and a teardown script.
- Cover all five domains. Every one of the 22 curriculum bullets gets booklet
  coverage and at least one lab, tracked in a coverage table. Build in order of
  exam weight so finished domains can be used while the rest are written.
- Where the labs run (Proxmox Talos, laptop kind, or both): open question.

## Left to the builder
Folder layout, tool versions (match the exam's Kubernetes version, reported as
v1.37; verify), lab count per topic, check-script style.
