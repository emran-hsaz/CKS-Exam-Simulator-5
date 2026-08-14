#!/bin/bash
BK="/var/backups/cks-sim5"
userdel -r developer 2>/dev/null
if [ -f "$BK/daemon.json.q13" ]; then
  mv "$BK/daemon.json.q13" /etc/docker/daemon.json
else
  rm -f /etc/docker/daemon.json
fi
# remove the placeholder socket file setup may have created on nodes without docker
[ -f /var/run/docker.sock ] && [ ! -S /var/run/docker.sock ] && rm -f /var/run/docker.sock
systemctl restart docker 2>/dev/null || true
echo "Q13 reset done."
