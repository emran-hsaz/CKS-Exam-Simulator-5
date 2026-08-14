#!/bin/bash
BK="/var/backups/cks-sim5"
[ -f "$BK/kube-apiserver.yaml.q6" ] && \
  mv "$BK/kube-apiserver.yaml.q6" /etc/kubernetes/manifests/kube-apiserver.yaml
rm -f /etc/kubernetes/manifests/kube-apiserver.yaml.bak.q6   # legacy location
rm -rf /etc/kubernetes/logpolicy /var/log/kubernetes/audit-logs.txt
echo "Q6 reset done. (API server restarts - wait ~60s)"
