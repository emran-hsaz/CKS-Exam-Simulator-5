#!/bin/bash
# Namespace deletion removes the PeerAuthentication the candidate creates.
kubectl delete peerauthentication default -n app-ns --ignore-not-found 2>/dev/null
kubectl delete namespace app-ns --ignore-not-found
# The CRD is only removed if this simulator created the stub (a real Istio install
# has many more CRDs and must not be touched).
if kubectl get crd peerauthentications.security.istio.io >/dev/null 2>&1; then
  if ! kubectl get crd authorizationpolicies.security.istio.io >/dev/null 2>&1; then
    kubectl delete crd peerauthentications.security.istio.io --ignore-not-found 2>/dev/null
  fi
fi
echo "Q14 reset done."
