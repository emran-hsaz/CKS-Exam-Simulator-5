#!/bin/bash
BK="/var/backups/cks-sim5"
if [ -f "$BK/kubelet-config.yaml.q1" ]; then
  mv "$BK/kubelet-config.yaml.q1" /var/lib/kubelet/config.yaml
  systemctl restart kubelet 2>/dev/null
fi
if [ -f "$BK/etcd.yaml.q1" ]; then
  mv "$BK/etcd.yaml.q1" /etc/kubernetes/manifests/etcd.yaml
fi
# clean up backups written into the manifests dir by earlier versions of setup
rm -f /etc/kubernetes/manifests/etcd.yaml.bak.q1 /var/lib/kubelet/config.yaml.bak.q1
echo "Q1 reset done."
