#!/bin/bash
echo "Setting up Q10 — node upgrade scenario..."
echo ""
echo "Current node versions:"
kubectl get nodes -o wide 2>/dev/null || echo "(kubectl not available here — run from control plane)"
echo ""
# Record the observed worker version so the checker can tell an actual upgrade
# apart from a cluster that simply happens to be consistent already.
mkdir -p /var/lib/cks-sim5
WORKER=$(kubectl get nodes --no-headers 2>/dev/null | grep -v 'control-plane\|master' | awk '{print $1}' | head -1)
if [ -n "$WORKER" ]; then
  WV=$(kubectl get node "$WORKER" --no-headers 2>/dev/null | awk '{print $5}')
  echo "worker=$WORKER" > /var/lib/cks-sim5/q10.state
  echo "version_at_setup=$WV" >> /var/lib/cks-sim5/q10.state
  if [ "$WV" = "v1.30.0" ]; then
    echo "staged=true" >> /var/lib/cks-sim5/q10.state
    echo "✔ Worker $WORKER is on $WV — upgrade scenario is ready."
  else
    echo "staged=false" >> /var/lib/cks-sim5/q10.state
    echo "⚠️  Worker $WORKER is on $WV, not v1.30.0."
    echo "    This playground cannot be downgraded, so the upgrade task cannot be staged here."
    echo "    The grader will report 'environment not supported' rather than award free marks."
  fi
else
  echo "staged=false" > /var/lib/cks-sim5/q10.state
  echo "⚠️  No separate worker node found."
fi

echo "This question requires a worker node on kubelet v1.30.0 with the v1.30 apt repo configured."
echo "Steps: drain → ssh → apt-get install kubeadm=1.30.1-* → kubeadm upgrade node →"
echo "       apt-get install kubelet=1.30.1-* kubectl=1.30.1-* → restart kubelet → uncordon"
