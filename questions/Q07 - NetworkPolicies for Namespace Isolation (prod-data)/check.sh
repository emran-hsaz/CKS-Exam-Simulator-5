#!/bin/bash
MARKS=7
RED='\033[0;31m'; GREEN='\033[0;32m'; YELLOW='\033[1;33m'; CYAN='\033[0;36m'; BOLD='\033[1m'; NC='\033[0m'
pass() { echo -e "  ${GREEN}✔ CORRECT${NC}  $1"; }
fail() { echo -e "  ${RED}✘ WRONG${NC}    $1"; }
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
hdr "Q7 | NetworkPolicies for Namespace Isolation (7 pts)"
chk "NetworkPolicy deny-policy exists in prod" "$(kubectl get netpol deny-policy -n prod >/dev/null 2>&1 && echo true || echo false)" && ((passed++))
# `jsonpath={.spec.ingress}` prints "[]" for an explicitly-empty list, so the old
# `-z` test rejected the perfectly valid `ingress: []` form. Parse it instead, and
# actually verify the podSelector is empty (the question says block ALL ingress).
denyall=$(kubectl get netpol deny-policy -n prod -o json 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print('false'); raise SystemExit
s=d.get('spec',{}) or {}
no_rules = not (s.get('ingress') or [])
all_pods = not (s.get('podSelector') or {})
has_ing  = 'Ingress' in (s.get('policyTypes') or [])
print('true' if no_rules and all_pods and has_ing else 'false')" 2>/dev/null)
chk "deny-policy blocks all ingress (empty podSelector, no ingress rules)" "$([ "$denyall" = "true" ] && echo true || echo false)" && ((passed++))
chk "NetworkPolicy allow-from-prod exists in data" "$(kubectl get netpol allow-from-prod -n data >/dev/null 2>&1 && echo true || echo false)" && ((passed++))
# accept matchLabels OR matchExpressions, and reject a stray wide-open peer
allowsel=$(kubectl get netpol allow-from-prod -n data -o json 2>/dev/null | python3 -c "
import sys,json
try: d=json.load(sys.stdin)
except Exception: print('false'); raise SystemExit
s=d.get('spec',{}) or {}
rules=s.get('ingress') or []
if len(rules)!=1: print('false'); raise SystemExit
peers=rules[0].get('from') or []
if len(peers)!=1: print('false'); raise SystemExit
nsel=peers[0].get('namespaceSelector')
if nsel is None: print('false'); raise SystemExit
ok = (nsel.get('matchLabels',{}) or {}).get('env')=='prod'
for e in (nsel.get('matchExpressions') or []):
    if e.get('key')=='env' and e.get('operator')=='In' and 'prod' in (e.get('values') or []):
        ok=True
print('true' if ok else 'false')" 2>/dev/null)
chk "allow-from-prod allows only namespaces labeled env=prod" "$([ "$allowsel" = "true" ] && echo true || echo false)" && ((passed++))
score_line $passed $checks
