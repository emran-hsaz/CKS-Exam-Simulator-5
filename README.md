# CKS Exam Simulator 5

16 exam-style CKS questions with the original exam resource names, namespaces, file paths and weights — **109 points total**.

> ⚠️ **Requires a real Kubernetes cluster with root access.** Use [killercoda.com/playgrounds/scenario/cks](https://killercoda.com/playgrounds/scenario/cks). Setup scripts modify kubelet config, static pod manifests and cluster state — never run this on a cluster you care about.

---

## Quick start

```bash
git clone https://github.com/emran-hsaz/CKS-Exam-Simulator-5.git
cd CKS-Exam-Simulator-5
export PATH="$PWD:$PATH"
```

Optional, matches the real exam environment:

```bash
alias k=kubectl
echo 'set expandtab tabstop=2 shiftwidth=2' > ~/.vimrc
```

---

## Commands

```bash
setup 2      # prepare the cluster for question 2
q 2          # read the question
             # ... solve it ...
check 2      # grade your answer
reset 2      # clean up and start over
```

Long form works too: `./cks setup 2`, `./cks list`, `./cks q 2`, `./cks check 2`, `./cks reset 2`.

Batch: `./setup-all` and `./check-all`.

`check` exit codes — `0` full marks, `1` partial, `2` no credit.

---

## Questions

| #  | Topic                                                        | Domain                                 | Marks |
|----|--------------------------------------------------------------|----------------------------------------|-------|
| 1  | Harden the Kubelet and etcd (CIS Benchmark)                  | Cluster Setup                          | 6     |
| 2  | Create a TLS Secret for clever-cactus                        | Cluster Hardening                      | 7     |
| 3  | Fix Vulnerable Dockerfile & Manifest (subtle-bee)            | Supply Chain Security                  | 7     |
| 4  | Find & Contain the Pod Reading /dev/mem (ollama)             | Monitoring, Logging & Runtime Security | 7     |
| 5  | Enforce Container Immutability on lamp-deployment            | Minimize Microservice Vulnerabilities  | 7     |
| 6  | Implement and Extend an API Server Audit Policy              | Monitoring, Logging & Runtime Security | 7     |
| 7  | NetworkPolicies for Namespace Isolation (prod / data)        | Cluster Hardening                      | 7     |
| 8  | Cilium Ingress with TLS Termination + HTTP→HTTPS Redirect    | Cluster Hardening                      | 7     |
| 9  | Lock Down ServiceAccount Token Automounting (stats-monitor)  | Minimize Microservice Vulnerabilities  | 7     |
| 10 | Upgrade a Worker Node by One Patch Version (apt + kubeadm)   | Cluster Setup                          | 6     |
| 11 | Vulnerable Package (libcrypto3 3.1.4-r5) + SPDX SBOM         | Supply Chain Security                  | 7     |
| 12 | Fix Deployment for Restricted Pod Security Standard          | Minimize Microservice Vulnerabilities  | 7     |
| 13 | Harden the Docker Daemon (developer, root group, no TCP)     | System Hardening                       | 7     |
| 14 | Istio Sidecar Injection + Namespace-wide mTLS                | Cluster Hardening                      | 7     |
| 15 | ImagePolicyWebhook Admission Control (bouncer)               | Supply Chain Security                  | 7     |
| 16 | Secure the API Server (anonymous, Node,RBAC, NodeRestriction)| Cluster Setup                          | 6     |
|    | **Total**                                                    |                                        | **109** |

---

## Notes that matter

**Q1, Q6, Q15, Q16 restart the control plane.** They edit `/etc/kubernetes/manifests/` or the kubelet config. After saving, wait ~60s before checking. The kubelet only watches the *manifest* file — not the config files it references — so after editing an audit policy or admission config you must force a restart:

```bash
touch /etc/kubernetes/manifests/kube-apiserver.yaml
```

**Q16 breaks unauthenticated kubectl.** Once secured, use `kubectl --kubeconfig /etc/kubernetes/admin.conf`.

**Q10 needs a two-node cluster** with a worker one patch version behind. It cannot be staged on a single-node playground — the grader reports "environment not supported" and scores 0 rather than failing your answer. Use a killer.sh-style environment.

**Q4 does not install Falco.** If the playground has no Falco DaemonSet in namespace `falco`, find the offending pod with `kubectl -n ollama get deploy -o yaml` or `crictl`. Falco itself is not graded — only the containment is.

**Q8 creates a `cilium` IngressClass** if one isn't already present, so the Ingress can be graded without a full Cilium install. `curl -L http://web.k8s.local` only works with real Cilium.

**Q11 needs internet** — setup installs the `bom` CLI (and `trivy`) from the network.

**Backups live in `/var/backups/cks-sim5/`** — never inside `/etc/kubernetes/manifests/`, since the kubelet treats every non-hidden file there as a static pod manifest.

**Always use `kubectl apply`** — never `kubectl replace --force` on Deployments.

---

## Self-audit

`./audit` runs a question through a full isolation cycle: clean → setup → baseline check (proves setup doesn't pre-solve the task) → reference solution → grading → a deliberate wrong answer → reset → post-reset check.

```bash
./audit 3        # one question
./audit all      # all 16 (~25 min; Q1/6/15/16 restart the control plane)
```

Reference solutions and negative tests live in `audit-lib.sh`. Run this after changing any setup, checker or reset script.

All 16 questions are validated: correct answers score full marks, wrong answers lose marks, no setup pre-solves its question, and every reset restores the pristine state.

---

## Known issue

The Q14 section of `CKS-Exam-Simulator-5.html` describes an older version of the task (`target-mtls`, `allow-client`, `client-ns`). The authoritative question is `questions/Q14 .../QUESTION.md` — sidecar injection, re-roll, and a namespace-wide `PeerAuthentication` named `default`. Follow `q 14`, not the HTML, for that one.

---

## Companion repos

| Repo | Questions | Notes |
|------|-----------|-------|
| [CKS-Exam-Simulator](https://github.com/emran-hsaz/CKS-Exam-Simulator) | 16 | Core CKS topics |
| [CKS-Exam-Simulator-2](https://github.com/emran-hsaz/CKS-Exam-Simulator-2) | 9 | AppArmor, Seccomp, gVisor, etcd encryption, kube-bench, OPA |
| [CKS-Exam-Simulator-3](https://github.com/emran-hsaz/CKS-Exam-Simulator-3) | 4 | Real exam twists |
| [CKS-Exam-Simulator-4](https://github.com/emran-hsaz/CKS-Exam-Simulator-4) | 16 | Different resource names and scenarios |
