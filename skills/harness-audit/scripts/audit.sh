#!/bin/bash
# Audit a project's Claude Code harness against HARNESS-ENGINEERING-PRACTICES.md (§14).
#   bash audit.sh [project-dir]        exit 0 = no CRITICAL failures, 1 = at least one, 3 = bad usage
# Bash 3.2 + jq. Read-only: never changes the project.
# Heuristic: it looks for files, hook registrations and rule text. A PASS means a control appears to exist,
# not that it works; prove that with the harness's own tests and one live check.
set -u
P="${1:-.}"
[ -d "$P" ] || { printf 'WHAT: %s is not a directory\nWHY:  the audit reads a project folder\nFIX:  pass the project root\n' "$P" >&2; exit 3; }
command -v jq >/dev/null || { printf 'WHAT: jq not found\nWHY:  settings.json is parsed with jq\nFIX:  brew install jq\n' >&2; exit 3; }
cd "$P" || exit 3

CRIT_FAIL=0; PASS=0; WARN=0
pass() { PASS=$((PASS + 1)); printf '  PASS  %s\n' "$1"; }
warn() { WARN=$((WARN + 1)); printf '  WARN  %s\n        FIX: %s\n' "$1" "$2"; }
crit() { CRIT_FAIL=$((CRIT_FAIL + 1)); printf '  FAIL  [critical] %s\n        WHY: %s\n        FIX: %s\n' "$1" "$2" "$3"; }

ROOT=""; for f in CLAUDE.md AGENTS.md; do [ -f "$f" ] && { ROOT="$f"; break; }; done
SETTINGS=".claude/settings.json"
has_hook() { [ -f "$SETTINGS" ] && jq -e --arg e "$1" '.hooks[$e] | length > 0' "$SETTINGS" >/dev/null 2>&1; }
# All text the harness rules could live in (rule files, hook scripts, settings).
rule_text() {
  { [ -f "$SETTINGS" ] && cat "$SETTINGS"
    find . -path ./node_modules -prune -o -path ./.git -prune -o \( -name '*guardrail*.json' -o -path '*hooks/*' \) -type f -print 2>/dev/null | head -50 | while read -r f; do cat "$f"; done
  } 2>/dev/null
}
RULES="$(rule_text)"
mentions() { printf '%s' "$RULES" | grep -Eq "$1"; }
exists_any() { for g in "$@"; do ls $g >/dev/null 2>&1 && return 0; done; return 1; }

echo "Instructions"
if [ -z "$ROOT" ]; then
  crit "no CLAUDE.md or AGENTS.md at the root" "the agent starts every session without the system's rules" "write a root file: what the system is, hard rules, verification commands, a map"
else
  pass "root instruction file: $ROOT"
  n=$(wc -l < "$ROOT" | tr -d ' ')
  if [ "$n" -le 100 ]; then pass "$ROOT is $n lines (≤ 100)"; else warn "$ROOT is $n lines (> 100)" "make it a router; move detail into docs read on demand"; fi
  if grep -Eqi 'make (check|test)|npm (run )?test|pnpm test|pytest|cargo test|go test|bash tests/' "$ROOT"; then pass "verification command listed"; else crit "no verification command in $ROOT" "the agent cannot prove its work" "add the exact command, e.g. 'make check must exit 0'"; fi
  if grep -Eqi 'why' "$ROOT"; then pass "rules carry reasons"; else warn "no 'why' found in $ROOT" "give each hard rule a one-line why (and an expiry if time-bound)"; fi
fi

echo "Guardrails"
if has_hook PreToolUse; then pass "PreToolUse hook registered"; else crit "no PreToolUse hook" "prose rules are not enforced (only ~4% of CLAUDE.md security rules have a control)" "register a guard hook that denies the core floor"; fi
if mentions 'push.{0,40}(force|-f)|--force'; then pass "force-push is guarded"; else crit "no force-push rule found" "history loss is irreversible" "deny 'git push --force|-f|+refspec' in the guard"; fi
if mentions '\\\.env|\.env'; then pass ".env / secrets rule found"; else crit "no .env / secrets rule found" "secrets entering context can leak to logs and transcripts" "deny reading .env and key files (allow .env.example)"; fi
if mentions 'brm|rm -rf|rm-rf'; then pass "rm -rf is guarded"; else warn "no rm -rf rule found" "deny rm -rf outside build output"; fi
if mentions 'settings(\\\.local)?\\\.json|settings\.json|hooks/'; then pass "guard protects its own config"; else warn "guard does not protect hook wiring" "deny Edit/Write on .claude/settings*.json and the hook scripts"; fi
if mentions '"?(what|WHAT)"?[: ]'; then pass "block messages have WHAT/WHY/FIX"; else warn "block messages lack WHAT/WHY/FIX" "give every rule what, why and fix so the agent can repair itself"; fi

echo "State"
if exists_any 'feature_list.json' 'avatars/*/feature_list.json' 'features.json'; then pass "feature list present"; else warn "no feature list" "track features as behaviour + verification + state + evidence (WIP = 1)"; fi
if exists_any 'PROGRESS.md' 'progress.md' 'docs/PROGRESS.md' 'docs/SESSION_NOTES.md' 'avatars/*/progress.md'; then pass "progress / session notes present"; else warn "no progress file" "keep a Current State block the next session reads first"; fi
if exists_any 'DECISIONS.md' 'docs/DECISIONS.md' 'docs/adr' 'docs/decisions'; then pass "decision log present"; else warn "no decision log" "record decision, reason, rejected option"; fi

echo "Verification"
if has_hook Stop; then pass "Stop hook registered (done is gated)"; else warn "no Stop hook" "block 'done' while the active feature's check fails"; fi
if exists_any 'scripts/verify-feature.sh' 'scripts/verify*'; then pass "verification gate script present"; else warn "no verification gate script" "only a script that runs the check may set a feature to passing"; fi
if exists_any 'tests/*' 'test/*'; then
  if grep -rEqsl 'guard|hook|deny' tests test 2>/dev/null; then pass "harness has its own tests"; else warn "tests do not exercise the guard" "test every rule both ways (must block, must allow) and fail-closed"; fi
else warn "no tests folder" "the harness itself needs tests (60% of public harnesses have none)"; fi

echo "Observability, evals, cost"
if has_hook PostToolUse; then pass "PostToolUse hook registered (audit log)"; else warn "no PostToolUse hook" "log one redacted JSONL line per tool call"; fi
if has_hook SessionStart; then pass "SessionStart hook registered (clock-in, rules survive compaction)"; else warn "no SessionStart hook" "inject state and critical rules at start and after compaction"; fi
if exists_any 'evals' 'evals.jsonl' 'avatars/*/evals.jsonl' 'eval'; then pass "eval set present"; else warn "no eval set" "20-50 frozen tasks with a no-harness baseline arm; see harness-evals-cost"; fi
if grep -rEqsl 'session_cost|cost.*jsonl|\.harness/cost' . --include='*.json' --include='*.sh' --include='*.py' --include='*.md' 2>/dev/null; then pass "cost metering present"; else warn "no cost metering" "measure tokens per task, then cap (session_cost.py)"; fi

echo
echo "passed: $PASS  warnings: $WARN  critical failures: $CRIT_FAIL"
echo "(heuristic scan: PASS = a control appears to exist; run the harness tests to prove it works)"
[ "$CRIT_FAIL" -eq 0 ]
