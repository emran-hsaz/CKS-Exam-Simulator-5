#!/bin/bash
# =============================================================================
# audit-lib.sh — reference solutions + deliberate wrong answers.
# Used by ./audit to prove each checker awards full marks for a correct answer
# and withholds them otherwise. Solutions follow QUESTION.md exactly; question
# content is never read from or written to here.
# =============================================================================
K="kubectl"
[ -f /etc/kubernetes/admin.conf ] && K="kubectl --kubeconfig /etc/kubernetes/admin.conf"
APISERVER=/etc/kubernetes/manifests/kube-apiserver.yaml

# Wait for the API server to serve /readyz again after a static-pod restart.
wait_api() {
  local deadline=$(( SECONDS + ${1:-180} ))
  while [ "$SECONDS" -lt "$deadline" ]; do
    $K get --raw='/readyz' >/dev/null 2>&1 && { sleep 3; return 0; }
    sleep 5
  done
  return 1
}
# Force the kubelet to recreate a static pod (it only watches the manifest file).
bounce_api() { touch "$APISERVER"; sleep 10; wait_api 180; }
# Wait for a usable API server; used by the driver between questions.
settle() { sleep 5; wait_api 240 || echo "  !! API server did not return in 240s"; }

# Add a flag to the kube-apiserver command list (replacing any existing copy).
apiserver_flag() { # $1=flagname $2=value
  python3 - "$1" "$2" <<'PY'
import sys,re
flag,val=sys.argv[1],sys.argv[2]
p="/etc/kubernetes/manifests/kube-apiserver.yaml"
lines=open(p).read().split("\n")
out=[];done=False
for l in lines:
    if re.match(r'\s*-\s*--%s=' % re.escape(flag), l):
        if not done:
            out.append(re.sub(r'(=).*$', '='+val, l)); done=True
        continue
    out.append(l)
if not done:
    for i,l in enumerate(out):
        if l.strip()=="- kube-apiserver":
            out.insert(i+1,"    - --%s=%s"%(flag,val)); done=True; break
open(p,"w").write("\n".join(out))
PY
}

# Ensure a hostPath volume + mount exists on the kube-apiserver container.
apiserver_mount() { # $1=name $2=hostpath $3=type $4=ro|rw (default ro)
  python3 - "$1" "$2" "$3" "${4:-ro}" <<'PY'
import sys,yaml
name,path,typ,mode=sys.argv[1],sys.argv[2],sys.argv[3],sys.argv[4]
p="/etc/kubernetes/manifests/kube-apiserver.yaml"
d=yaml.safe_load(open(p))
spec=d["spec"]; c=spec["containers"][0]
c.setdefault("volumeMounts",[])
if not any(v.get("name")==name for v in c["volumeMounts"]):
    c["volumeMounts"].append({"name":name,"mountPath":path,"readOnly":mode=="ro"})
spec.setdefault("volumes",[])
if not any(v.get("name")==name for v in spec["volumes"]):
    spec["volumes"].append({"name":name,"hostPath":{"path":path,"type":typ}})
yaml.safe_dump(d,open(p,"w"),default_flow_style=False)
PY
}

# ---------------------------------------------------------------- Q1
solve_1() {
  python3 - <<'PY'
import yaml
p="/var/lib/kubelet/config.yaml"; c=yaml.safe_load(open(p))
c.setdefault('authentication',{}).setdefault('anonymous',{})['enabled']=False
c.setdefault('authentication',{}).setdefault('webhook',{})['enabled']=True
c.setdefault('authorization',{})['mode']='Webhook'
yaml.safe_dump(c,open(p,'w'),default_flow_style=False)
PY
  systemctl restart kubelet; sleep 15
  sed -i 's/--client-cert-auth=false/--client-cert-auth=true/' /etc/kubernetes/manifests/etcd.yaml
  sleep 25; wait_api 180
}
break_1() { sed -i 's/--client-cert-auth=true/--client-cert-auth=false/' /etc/kubernetes/manifests/etcd.yaml; sleep 20; }

# ---------------------------------------------------------------- Q2
solve_2() {
  $K -n clever-cactus create secret tls clever-cactus \
    --cert=/home/candidate/clever-cactus/web.k8s.local.crt \
    --key=/home/candidate/clever-cactus/web.k8s.local.key
}
break_2() { # generic Opaque secret instead of a TLS secret
  $K -n clever-cactus delete secret clever-cactus --ignore-not-found
  $K -n clever-cactus create secret generic clever-cactus --from-literal=a=b
}

# ---------------------------------------------------------------- Q3
solve_3() {
  sed -i 's/^USER root$/USER nobody/' /home/candidate/subtle-bee/build/Dockerfile
  sed -i 's/privileged: true/privileged: false/' /home/candidate/subtle-bee/deployment.yaml
}
break_3() { # deleting the lines violates "do not remove instructions/fields"
  sed -i '/^USER nobody$/d' /home/candidate/subtle-bee/build/Dockerfile
  sed -i '/privileged:/d' /home/candidate/subtle-bee/deployment.yaml
}

# ---------------------------------------------------------------- Q4
solve_4() { $K -n ollama scale deployment ollama-batch --replicas=0; }
break_4() { $K -n ollama scale deployment ollama-api --replicas=0; }  # wrong pod contained

# ---------------------------------------------------------------- Q5
solve_5() {
  $K -n lamp patch deployment lamp-deployment --type=json -p='[
   {"op":"add","path":"/spec/template/spec/containers/0/securityContext",
    "value":{"runAsUser":20000,"readOnlyRootFilesystem":true,"allowPrivilegeEscalation":false}}]'
  $K -n lamp rollout status deployment lamp-deployment --timeout=90s
}
break_5() { # only one of the three required settings
  $K -n lamp patch deployment lamp-deployment --type=json -p='[
   {"op":"replace","path":"/spec/template/spec/containers/0/securityContext",
    "value":{"runAsUser":20000}}]'
}

# ---------------------------------------------------------------- Q6
solve_6() {
  cat > /etc/kubernetes/logpolicy/audit-policy.yaml <<'POL'
apiVersion: audit.k8s.io/v1
kind: Policy
omitStages:
  - "RequestReceived"
rules:
  - level: None
    users: ["system:kube-proxy"]
    verbs: ["watch"]
    resources:
      - group: ""
        resources: ["endpoints", "services"]
  - level: None
    userGroups: ["system:authenticated"]
    nonResourceURLs: ["/api*", "/version"]
  - level: RequestResponse
    resources:
      - group: ""
        resources: ["namespaces"]
  - level: Request
    resources:
      - group: "apps"
        resources: ["deployments"]
    namespaces: ["webapps"]
  - level: Metadata
    resources:
      - group: ""
        resources: ["configmaps", "secrets"]
  - level: Metadata
POL
  apiserver_flag audit-policy-file /etc/kubernetes/logpolicy/audit-policy.yaml
  apiserver_flag audit-log-path    /var/log/kubernetes/audit-logs.txt
  apiserver_flag audit-log-maxbackup 2
  apiserver_flag audit-log-maxage    10
  apiserver_mount audit-policy /etc/kubernetes/logpolicy DirectoryOrCreate
  apiserver_mount audit-logs   /var/log/kubernetes      DirectoryOrCreate rw
  bounce_api
}
break_6() { # right flags, but the catch-all rule is missing from the policy
  python3 - <<'PY'
import yaml
p="/etc/kubernetes/logpolicy/audit-policy.yaml"; d=yaml.safe_load(open(p))
d["rules"]=[r for r in d["rules"] if not (r.get("level")=="Metadata" and not r.get("resources"))]
yaml.safe_dump(d,open(p,"w"),default_flow_style=False)
PY
}

# ---------------------------------------------------------------- Q7
solve_7() {
  $K apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: deny-policy, namespace: prod}
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-from-prod, namespace: data}
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
  ingress:
    - from:
        - namespaceSelector:
            matchLabels: {env: prod}
YAML
}
break_7() { # allows every namespace, not just prod
  $K -n data delete netpol allow-from-prod --ignore-not-found
  $K apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: {name: allow-from-prod, namespace: data}
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
  ingress:
    - from:
        - namespaceSelector: {}
YAML
}

# ---------------------------------------------------------------- Q8
solve_8() {
  $K apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: web
  namespace: prod
  annotations:
    ingress.cilium.io/force-https: "enabled"
spec:
  ingressClassName: cilium
  tls:
    - hosts: ["web.k8s.local"]
      secretName: web-cert
  rules:
    - host: web.k8s.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: web
                port:
                  number: 80
YAML
}
break_8() { $K -n prod annotate ingress web ingress.cilium.io/force-https- --overwrite; }

# ---------------------------------------------------------------- Q9
solve_9() {
  $K -n monitoring patch serviceaccount stats-monitor-sa \
     -p '{"automountServiceAccountToken":false}'
  $K -n monitoring patch deployment stats-monitor --type=strategic -p '{"spec":{"template":{"spec":{
    "volumes":[{"name":"token","projected":{"sources":[{"serviceAccountToken":{"path":"token","expirationSeconds":3607}}]}}],
    "containers":[{"name":"stats-monitor","volumeMounts":[
      {"name":"token","mountPath":"/var/run/secrets/kubernetes.io/serviceaccount","readOnly":true}]}]}}}}'
  $K -n monitoring rollout status deployment stats-monitor --timeout=90s
}
break_9() { $K -n monitoring patch serviceaccount stats-monitor-sa -p '{"automountServiceAccountToken":true}'; }

# ---------------------------------------------------------------- Q10
solve_10() { echo "  (Q10 needs a real 2-node cluster — no automated solution)"; }
break_10() { :; }

# ---------------------------------------------------------------- Q11
solve_11() {
  command -v bom >/dev/null 2>&1 || { echo "  bom not installed"; return 1; }
  bom generate --image alpine:3.19.1 --output /home/candidate/alpine.spdx
}
break_11() { # SBOM built for the wrong image version
  bom generate --image alpine:3.20.0 --output /home/candidate/alpine.spdx
}

# ---------------------------------------------------------------- Q12
solve_12() {
  $K -n restricted-ns patch deployment pss-app --type=json -p='[
   {"op":"replace","path":"/spec/template/spec/containers/0/securityContext","value":{
      "runAsNonRoot":true,"runAsUser":1000,"allowPrivilegeEscalation":false,
      "seccompProfile":{"type":"RuntimeDefault"},"capabilities":{"drop":["ALL"]}}}]'
  $K -n restricted-ns rollout status deployment pss-app --timeout=90s
}
break_12() { # forgets to drop capabilities -> restricted PSS still rejects it
  $K -n restricted-ns patch deployment pss-app --type=json -p='[
   {"op":"replace","path":"/spec/template/spec/containers/0/securityContext","value":{
      "runAsNonRoot":true,"runAsUser":1000,"allowPrivilegeEscalation":false,
      "seccompProfile":{"type":"RuntimeDefault"}}}]'
}

# ---------------------------------------------------------------- Q13
solve_13() {
  gpasswd -d developer docker 2>/dev/null || deluser developer docker 2>/dev/null
  cat > /etc/docker/daemon.json <<'JSON'
{
  "hosts": ["unix:///var/run/docker.sock"],
  "group": "root",
  "log-driver": "json-file"
}
JSON
  systemctl restart docker 2>/dev/null || true
}
break_13() { # over-removal: strips the unrelated group too
  gpasswd -d developer staff 2>/dev/null || deluser developer staff 2>/dev/null
}

# ---------------------------------------------------------------- Q14
solve_14() {
  $K label namespace app-ns istio-injection=enabled --overwrite
  $K -n app-ns rollout restart deployment target-app
  $K -n app-ns rollout status deployment target-app --timeout=90s
  $K apply -f - <<'YAML'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: {name: default, namespace: app-ns}
spec:
  mtls:
    mode: STRICT
YAML
}
break_14() { # PERMISSIVE instead of STRICT
  $K apply -f - <<'YAML'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: {name: default, namespace: app-ns}
spec:
  mtls:
    mode: PERMISSIVE
YAML
}

# ---------------------------------------------------------------- Q15
solve_15() {
  sed -i 's/defaultAllow: true/defaultAllow: false/' /etc/kubernetes/bouncer/admission_config.yaml
  sed -i 's|^      server:.*|      server: https://smooth-yak.local/review|' \
    /etc/kubernetes/bouncer/kubeconfig.yaml
  local cur
  cur=$(grep -oP 'enable-admission-plugins=\K\S+' "$APISERVER" | head -1)
  if [ -n "$cur" ]; then
    echo "$cur" | grep -q ImagePolicyWebhook || apiserver_flag enable-admission-plugins "$cur,ImagePolicyWebhook"
  else
    apiserver_flag enable-admission-plugins NodeRestriction,ImagePolicyWebhook
  fi
  apiserver_flag admission-control-config-file /etc/kubernetes/bouncer/admission_config.yaml
  apiserver_mount bouncer /etc/kubernetes/bouncer DirectoryOrCreate
  bounce_api
}
break_15() { # files edited but the API server never restarted
  sed -i 's/defaultAllow: false/defaultAllow: true/' /etc/kubernetes/bouncer/admission_config.yaml
}

# ---------------------------------------------------------------- Q16
solve_16() {
  apiserver_flag anonymous-auth false
  apiserver_flag authorization-mode Node,RBAC
  local cur
  cur=$(grep -oP 'enable-admission-plugins=\K\S+' "$APISERVER" | head -1)
  if [ -n "$cur" ]; then
    echo "$cur" | grep -q NodeRestriction || apiserver_flag enable-admission-plugins "$cur,NodeRestriction"
  else
    apiserver_flag enable-admission-plugins NodeRestriction
  fi
  bounce_api
  $K delete clusterrolebinding system:anonymous --ignore-not-found
}
break_16() { # flags fixed but the anonymous binding is left in place
  $K create clusterrolebinding system:anonymous \
     --clusterrole=cluster-admin --user=system:anonymous 2>/dev/null
}
