#!/bin/bash
echo "Setting up Q8 — web Service + web-cert Secret in prod..."
kubectl create namespace prod --dry-run=client -o yaml | kubectl apply -f -
# The question states a default Cilium IngressClass is already configured, so the
# environment must provide it. Create it only if a real Cilium install has not.
kubectl get ingressclass cilium >/dev/null 2>&1 || kubectl apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: IngressClass
metadata:
  name: cilium
  annotations:
    ingressclass.kubernetes.io/is-default-class: "true"
spec:
  controller: cilium.io/ingress-controller
YAML
kubectl label namespace prod env=prod --overwrite
kubectl -n prod create deployment web --image=nginx:alpine --dry-run=client -o yaml | kubectl apply -f -
kubectl -n prod expose deployment web --port=80 --dry-run=client -o yaml | kubectl apply -f -
TMP=$(mktemp -d)
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout "$TMP/tls.key" -out "$TMP/tls.crt" -subj "/CN=web.k8s.local" 2>/dev/null
kubectl -n prod create secret tls web-cert --cert="$TMP/tls.crt" --key="$TMP/tls.key" \
  --dry-run=client -o yaml | kubectl apply -f -
rm -rf "$TMP"
echo ""
echo "Done. Service web and Secret web-cert exist in namespace prod. Create the Ingress."
