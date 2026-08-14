#!/bin/bash
kubectl delete ingress web -n prod --ignore-not-found
kubectl delete svc web -n prod --ignore-not-found
kubectl delete deployment web -n prod --ignore-not-found
kubectl delete secret web-cert -n prod --ignore-not-found
# only remove the IngressClass this simulator created (leave a real Cilium alone)
if [ "$(kubectl get ingressclass cilium -o jsonpath='{.spec.controller}' 2>/dev/null)" = "cilium.io/ingress-controller" ]; then
  kubectl delete ingressclass cilium --ignore-not-found 2>/dev/null
fi
kubectl delete namespace prod --ignore-not-found
echo "Q8 reset done."
