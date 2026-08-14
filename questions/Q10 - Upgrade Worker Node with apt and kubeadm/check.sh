#!/bin/bash
MARKS=6
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
pass() { echo -e "  ${GREEN}✔ CORRECT${NC}  $1"; }
fail() { echo -e "  ${RED}✘ WRONG${NC}    $1"; }
warn() { echo -e "  ${YELLOW}⚠ NOTE${NC}     $1"; }
hdr()  { echo ""; echo -e "${CYAN}════════════════════════════════════════════════${NC}"; echo -e "${BOLD}$1${NC}"; echo -e "${CYAN}════════════════════════════════════════════════${NC}"; }
chk() { if [ "$2" = "true" ]; then pass "$1"; return 0; else fail "$1"; return 1; fi; }
score_line() {
  local passed=$1 checks=$2 score=0 p=0
  [ "$checks" -gt 0 ] && score=$(( passed * MARKS / checks ))
  [ "$passed" -eq "$checks" ] && score=$MARKS
  [ "$MARKS" -gt 0 ] && p=$(( score * 100 / MARKS ))
  if [ "$score" -eq "$MARKS" ]; then echo -e "\n  ${GREEN}${BOLD}Score: $score/$MARKS ($p%) — Perfect!${NC}\n"
  elif [ "$score" -gt 0 ]; then  echo -e "\n  ${YELLOW}${BOLD}Score: $score/$MARKS ($p%) — Keep going!${NC}\n"
  else                           echo -e "\n  ${RED}${BOLD}Score: $score/$MARKS ($p%) — Try again!${NC}\n"; fi
  # exit code reflects the result so this can be driven from CI / a test harness:
  #   0 = full marks, 1 = partial credit, 2 = no credit
  if   [ "$score" -eq "$MARKS" ]; then return 0
  elif [ "$score" -gt 0 ];        then return 1
  else                                 return 2; fi
}

# Poll a jsonpath until it is non-empty and > 0, so a Deployment that is still
# rolling out is not scored as a wrong answer. Usage: wait_num <secs> <args...>
wait_num() {
  local timeout=$1; shift
  local deadline=$(( SECONDS + timeout )) v
  while :; do
    v=$(kubectl "$@" 2>/dev/null)
    [ -n "$v" ] && [ "$v" -gt 0 ] 2>/dev/null && { echo "$v"; return 0; }
    [ "$SECONDS" -ge "$deadline" ] && { echo "${v:-0}"; return 1; }
    sleep 3
  done
}
passed=0; checks=4
hdr "Q10 | Upgrade Worker Node (6 pts)"

# --- Environment capability check: this question needs a SEPARATE worker node ---
NODES=$(kubectl get nodes --no-headers 2>/dev/null | wc -l)
WORKER=$(kubectl get nodes --no-headers 2>/dev/null | grep -v 'control-plane\|master' | awk '{print $1}' | head -1)

if [ -z "$WORKER" ]; then
  echo ""
  warn "This question requires a MULTI-NODE cluster with a separate worker node."
  warn "The current cluster has $NODES node(s) and no dedicated worker."
  warn "Node upgrades cannot be practiced on a single-node Killercoda playground —"
  warn "use a killer.sh-style 2-node environment (control plane + worker) for this task."
  echo ""
  echo -e "  ${YELLOW}${BOLD}Score: 0/$MARKS — environment not supported (not a bug in your answer).${NC}\n"
  exit 0
fi

# --- Refuse to grade unless setup could actually stage the scenario. ---
# Without this, a healthy cluster whose nodes already match scores full marks
# for doing no work at all.
STATE=/var/lib/cks-sim5/q10.state
if ! grep -q '^staged=true' "$STATE" 2>/dev/null; then
  echo ""
  warn "The node-upgrade scenario was not staged on this cluster."
  if [ -f "$STATE" ]; then
    warn "Worker was already at $(grep '^version_at_setup=' "$STATE" | cut -d= -f2) when setup ran (needs v1.30.0)."
  else
    warn "Run './cks setup 10' first."
  fi
  warn "A worker cannot be downgraded on a Killercoda playground — use a"
  warn "killer.sh-style 2-node environment staged one patch version behind."
  echo ""
  echo -e "  ${YELLOW}${BOLD}Score: 0/$MARKS — environment not supported (not a bug in your answer).${NC}\n"
  exit 0
fi

# --- Version-agnostic: the worker must match the control-plane version ---
CP_VER=$(kubectl get nodes --no-headers 2>/dev/null | grep -E 'control-plane|master' | awk '{print $5}' | head -1)
W_VER=$(kubectl get node "$WORKER" --no-headers 2>/dev/null | awk '{print $5}')
st=$(kubectl get node "$WORKER" --no-headers 2>/dev/null | awk '{print $2}')

chk "Worker node $WORKER is Ready" "$([ "$st" = "Ready" ] && echo true || echo false)" && ((passed++))
chk "Worker node $WORKER is not cordoned" "$([ -n "$st" ] && ! echo "$st" | grep -qw 'SchedulingDisabled' && echo true || echo false)" && ((passed++))
chk "Worker kubelet version matches control plane ($CP_VER)" "$([ -n "$CP_VER" ] && [ "$W_VER" = "$CP_VER" ] && echo true || echo false)" && ((passed++))
nr=$(kubectl get nodes --no-headers 2>/dev/null | awk '{print $2}' | grep -v '^Ready$' | wc -l)
chk "All cluster nodes are Ready" "$([ "$nr" = "0" ] && echo true || echo false)" && ((passed++))

score_line $passed $checks
