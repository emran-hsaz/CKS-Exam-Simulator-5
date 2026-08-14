#!/bin/bash
echo "Setting up Q13 — insecure Docker daemon configuration..."
id developer &>/dev/null || useradd -m developer
groupadd docker 2>/dev/null || true
usermod -aG docker developer
groupadd staff 2>/dev/null || true
usermod -aG staff developer   # a second group — must NOT be removed
mkdir -p /etc/docker /var/backups/cks-sim5
# preserve any pre-existing daemon.json so reset can put the node back
[ -f /etc/docker/daemon.json ] && [ ! -f /var/backups/cks-sim5/daemon.json.q13 ] && \
  cp /etc/docker/daemon.json /var/backups/cks-sim5/daemon.json.q13
cat > /etc/docker/daemon.json <<'JSON'
{
  "hosts": ["unix:///var/run/docker.sock", "tcp://0.0.0.0:2375"],
  "group": "docker",
  "log-driver": "json-file"
}
JSON
touch /var/run/docker.sock 2>/dev/null || true
chown root:docker /var/run/docker.sock 2>/dev/null || true
systemctl restart docker 2>/dev/null || true
echo ""
echo "Done."
echo "  developer groups: $(groups developer 2>/dev/null)"
echo "  daemon.json listens on tcp://0.0.0.0:2375 and uses group docker — fix it."
