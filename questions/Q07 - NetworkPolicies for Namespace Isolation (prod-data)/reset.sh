#!/bin/bash
# Full teardown: Q7 owns both namespaces it creates. Q8 recreates `prod` itself,
# so keeping it here is unnecessary and leaks state between isolated runs.
kubectl delete netpol deny-policy -n prod --ignore-not-found 2>/dev/null
kubectl delete netpol allow-from-prod -n data --ignore-not-found 2>/dev/null
kubectl delete namespace data --ignore-not-found
kubectl delete namespace prod --ignore-not-found
echo "Q7 reset done."
