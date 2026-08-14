# CKS Exam Simulator 5

16 exam-style CKS questions on a real cluster — with setup, grading and reset for each one.
**109 points total.** Original exam resource names, namespaces, file paths and weights.

> ⚠️ **Needs a throwaway Kubernetes cluster with root access.**
> Setup scripts edit kubelet config, static pod manifests and cluster state.
> Use [killercoda.com/playgrounds/scenario/cks](https://killercoda.com/playgrounds/scenario/cks) — never a cluster you care about.

---

## Get started

```bash
git clone https://github.com/emran-hsaz/CKS-Exam-Simulator-5.git
cd CKS-Exam-Simulator-5
export PATH="$PWD:$PATH"
```

That's it — the scripts are already executable.

Optional, to match the real exam environment:

```bash
alias k=kubectl
echo 'set expandtab tabstop=2 shiftwidth=2' > ~/.vimrc
```

---

## How to use it

Work **one question at a time**. Each is independent — you don't need to run them in order.

```bash
setup 2      # 1. build the scenario on the cluster
q 2          # 2. read the question
             # 3. solve it in your terminal
check 2      # 4. get graded
reset 2      # 5. tear it down
```

Then move to the next one. A full pass is 16 rounds of that loop.

**A worked example — question 2:**

```bash
$ setup 2
Setting up Q2 — clever-cactus TLS scenario...
Done. Deployment clever-cactus is failing — Secret clever-cactus does not exist yet.

$ q 2
Create a TLS Secret named clever-cactus in the clever-cactus namespace...

$ kubectl -n clever-cactus create secret tls clever-cactus \
    --cert=/home/candidate/clever-cactus/web.k8s.local.crt \
    --key=/home/candidate/clever-cactus/web.k8s.local.key

$ check 2
  ✔ CORRECT  Secret clever-cactus exists in namespace clever-cactus
  ✔ CORRECT  Secret type is kubernetes.io/tls
  ✔ CORRECT  Deployment clever-cactus Pods are running
  Score: 7/7 (100%) — Perfect!

$ reset 2
```

**Partial credit is real.** Getting 2 of 3 criteria right scores 4/7, not 0 — the output shows exactly which criterion failed, so use it to find the gap rather than starting over.

**Stuck?** `reset 2 && setup 2` puts you back at a clean starting state.

### Other commands

| Command | What it does |
|---|---|
| `./cks list` | All 16 questions with marks |
| `./setup-all` | Build every scenario at once (sit a full mock exam) |
| `./check-all` | Grade everything and show a total |
| `./cks setup 2` | Long form — same as `setup 2` |

`check` exit codes: `0` full marks · `1` partial · `2` no credit.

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

There's also a browser study sheet — open `CKS-Exam-Simulator-5.html` for all 16 questions with detailed answers, search, progress tracking and light/dark themes.

---

## Before you hit a wall

**Q1, Q6, Q15, Q16 restart the control plane.** Wait ~60s after saving before running `check`.

**The kubelet only watches the manifest file — not the files it references.** After editing an audit policy or admission config, force a restart:

```bash
touch /etc/kubernetes/manifests/kube-apiserver.yaml
```

Skip this and your files will look right while the running API server still uses the old config.

**Q16 breaks unauthenticated kubectl.** Once secured, use `kubectl --kubeconfig /etc/kubernetes/admin.conf`.

**Q10 needs a two-node cluster** with a worker one patch version behind. It can't be staged on a single-node playground — the grader says "environment not supported" and scores 0 instead of failing your answer. Use a killer.sh-style environment.

**Q4 doesn't install Falco.** If there's no Falco DaemonSet in namespace `falco`, find the offending pod with `kubectl -n ollama get deploy -o yaml` or `crictl`. Falco isn't graded — only the containment is.

**Q8 creates a `cilium` IngressClass** if one isn't already there, so the Ingress can be graded without a full Cilium install. `curl -L http://web.k8s.local` only works with real Cilium.

**Q11 needs internet** — setup downloads the `bom` CLI and `trivy`.

**Use `kubectl apply`** — never `kubectl replace --force` on Deployments.

Backups taken by `setup` live in `/var/backups/cks-sim5/`, never in `/etc/kubernetes/manifests/` — the kubelet treats every non-hidden file in that directory as a static pod manifest.

---

## Verifying the simulator itself

`./audit` puts a question through a full isolation cycle: clean → setup → baseline check (proves setup doesn't pre-solve it) → reference solution → grading → a deliberate wrong answer → reset → post-reset check.

```bash
./audit 3        # one question
./audit all      # all 16 (~25 min)
```

Run it after changing any setup, checker or reset script. Reference solutions and negative tests live in `audit-lib.sh`.

---

## Latest update

Every question was audited and validated against a live cluster. What changed:

**Grading bugs fixed**

- **Q1** — a correct etcd answer could never score. `grep -c … || echo 0` emitted `"0\n0"`, so the comparison always failed.
- **Q3** — deleted files scored 3/7. The two negative checks passed when their file was missing.
- **Q8** — removing the HTTP→HTTPS annotation still passed, because the check matched the copy stored inside `last-applied-configuration`.
- **Q10** — awarded 6/6 for doing nothing on a healthy cluster. Now detects that the scenario can't be staged and refuses to grade.
- **Q11** — the image check could never pass for any answer. `bom` resolves tags to digests, so `3.19.1` never appears in the SBOM; it now grades on the `libcrypto3 3.1.4-r5` package instead.
- **Q13** — a malformed or empty `daemon.json` scored the "no TCP port" criterion.
- **Q16** — setup left `NodeRestriction` enabled, handing over one criterion for free.
- **Q5, Q7, Q15** — false negatives on valid answers: pod-level `runAsUser`, `ingress: []`, `matchExpressions` and quoted YAML values were all being marked wrong.

**Setup and reset**

- Backups no longer written into `/etc/kubernetes/manifests/`, where the kubelet was parsing them as competing static pod manifests.
- Backups are idempotent — re-running `setup` no longer overwrites the pristine copy, so `reset` can always restore.
- Q7 reset no longer keeps namespace `prod` for Q8; each question cleans up fully.
- Q13 preserves any pre-existing `/etc/docker/daemon.json` instead of destroying it.
- Q8 creates the Cilium IngressClass the question assumes exists.

**Usability**

- `setup 2` / `q 2` / `check 2` / `reset 2` as standalone commands.
- All scripts ship executable — no `chmod` needed after cloning.
- Checkers return meaningful exit codes.
- Readiness checks poll instead of sampling once, so checking straight after `kubectl apply` no longer costs marks.
- New `./audit` harness.
- Study sheet redesigned: light/dark themes, search, per-block copy buttons, progress tracking.

**Status:** all 16 give full marks for a correct answer and withhold them for a wrong one, no setup pre-solves its question, and every reset restores the starting state. Q10's grading path is unverified — it needs a two-node cluster to exercise.

---

## Companion repos

| Repo | Questions | Notes |
|------|-----------|-------|
| [CKS-Exam-Simulator](https://github.com/emran-hsaz/CKS-Exam-Simulator) | 16 | Core CKS topics |
| [CKS-Exam-Simulator-2](https://github.com/emran-hsaz/CKS-Exam-Simulator-2) | 9 | AppArmor, Seccomp, gVisor, etcd encryption, kube-bench, OPA |
| [CKS-Exam-Simulator-3](https://github.com/emran-hsaz/CKS-Exam-Simulator-3) | 4 | Real exam twists |
| [CKS-Exam-Simulator-4](https://github.com/emran-hsaz/CKS-Exam-Simulator-4) | 16 | Different resource names and scenarios |
