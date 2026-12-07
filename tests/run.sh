#!/bin/bash
# avatar-harness-skills test suite. Spends zero tokens. bash tests/run.sh
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PASS=0; FAIL=0; SKIP=0
skip() { SKIP=$((SKIP + 1)); printf '  skip %s\n' "$1"; }
ok()  { PASS=$((PASS + 1)); printf '  ok   %s\n' "$1"; }
bad() { FAIL=$((FAIL + 1)); printf '  FAIL %s\n' "$1"; [ -n "${2:-}" ] && printf '       %s\n' "$2"; }
check() { local n="$1"; shift; if "$@" >/dev/null 2>&1; then ok "$n"; else bad "$n"; fi; }
TMP="$(mktemp -d "${TMPDIR:-/tmp}/ahs-test.XXXXXX")"; trap 'rm -rf "$TMP"' EXIT
COST="$ROOT/skills/harness-evals-cost/scripts/session_cost.py"
AUDIT="$ROOT/skills/harness-audit/scripts/audit.sh"
FX="$ROOT/tests/fixtures/transcript.jsonl"

echo "skills"
for s in "$ROOT"/skills/*/; do
  n="$(basename "$s")"; f="$s/SKILL.md"
  check "$n: SKILL.md exists" test -s "$f"
  check "$n: front-matter name matches folder" grep -q "^name: $n$" "$f"
  check "$n: description says when to use" grep -Eq '^description: Use (when|to) ' "$f"
  lines=$(wc -l < "$f" | tr -d ' ')
  check "$n: under 200 lines ($lines)" test "$lines" -lt 200
done
check "practices guide present" grep -q '^## 14. Production-grade checklist' "$ROOT/docs/HARNESS-ENGINEERING-PRACTICES.md"

echo "cost meter"
out="$(python3 "$COST" measure "$FX" --avatar work --task t1 --log "$TMP/cost.jsonl")"
check "dedupes by message id (2 turns)" sh -c "printf '%s' '$out' | jq -e '.turns == 2'"
check "sums tokens exactly (3165)" sh -c "printf '%s' '$out' | jq -e '.tokens.total == 3165 and .tokens.cache_read == 2000'"
check "minutes from timestamps (6.0)" sh -c "printf '%s' '$out' | jq -e '.minutes == 6.0'"
check "no price assumed without --pricing" sh -c "printf '%s' '$out' | jq -e 'has(\"est_usd\") | not'"
echo '{"claude-haiku":{"input":1,"output":5,"cache_write":1.25,"cache_read":0.1}}' > "$TMP/p.json"
est="$(python3 "$COST" measure "$FX" --pricing "$TMP/p.json" | jq .est_usd)"
check "estimate with given prices ($est)" test "$est" = "0.0022"
check "log line appended" test "$(wc -l < "$TMP/cost.jsonl" | tr -d ' ')" = 1
for t in 1000 2000 3000 4000 5000; do echo "{\"avatar\":\"research\",\"tokens\":{\"total\":$t}}" >> "$TMP/cost.jsonl"; done
rep="$(python3 "$COST" report "$TMP/cost.jsonl")"
case "$rep" in *"research"*"3,000"*"4,000"*"6,000"*) ok "report p50/p80/cap (3,000/4,000/6,000)";; *) bad "report p50/p80/cap" "$rep";; esac
python3 "$COST" check "$FX" --cap 100000 >/dev/null; check "check under warn exits 0" test $? -eq 0
python3 "$COST" check "$FX" --cap 3500 >/dev/null; r=$?; check "check at 90% exits 1 ($r)" test $r -eq 1
python3 "$COST" check "$FX" --cap 3000 >/dev/null; r=$?; check "check over cap exits 2 ($r)" test $r -eq 2
python3 "$COST" measure /nonexistent.jsonl >/dev/null 2>"$TMP/err"; r=$?
check "missing transcript fails with WHAT/WHY/FIX" sh -c "[ $r -ne 0 ] && grep -q '^FIX:' '$TMP/err'"

echo "audit"
mkdir -p "$TMP/empty"
bash "$AUDIT" "$TMP/empty" >/dev/null; check "empty project fails critical" test $? -eq 1
cp -R "$ROOT/skills/harness-scaffold/template" "$TMP/tpl"
bash "$AUDIT" "$TMP/tpl" > "$TMP/audit.txt"; r=$?
check "scaffold template has no critical failures" test $r -eq 0
check "audit is read-only (no files created)" test -z "$(cd "$TMP/tpl" && find . -newer "$TMP/audit.txt" -type f)"

echo "scaffold template"
(cd "$TMP/tpl" && make setup >/dev/null 2>&1 && make check > "$TMP/tpl.txt" 2>&1); r=$?
n="$(sed -n 's/^passed: \([0-9]*\).*/\1/p' "$TMP/tpl.txt" | tail -1)"
if [ $r -eq 0 ]; then ok "template make check passes ($n tests)"; else bad "template make check" "$(tail -5 "$TMP/tpl.txt")"; fi
for f in README.md skills/harness-scaffold/SKILL.md; do
  check "$f states the real template test count ($n)" grep -q "$n tests" "$ROOT/$f"
  stale="$(grep -Eo '[0-9]+ (passing )?tests' "$ROOT/$f" | grep -Ev "^$n (passing )?tests$" | head -1)"
  if [ -z "$stale" ]; then ok "$f has no stale test count"; else bad "$f has no stale test count" "found \"$stale\", expected $n"; fi
done
cp -R "$ROOT/skills/harness-scaffold/template" "$TMP/min"
(cd "$TMP/min" && make setup >/dev/null 2>&1 && make minimal >/dev/null 2>&1 && make check > "$TMP/min.txt" 2>&1); r=$?
if [ $r -eq 0 ]; then ok "minimal profile: make check passes"; else bad "minimal profile: make check" "$(tail -5 "$TMP/min.txt")"; fi
check "minimal profile: optional tests skip, not fail" grep -Eq '^passed: [0-9]+  failed: 0  skipped: [1-9]' "$TMP/min.txt"
check "minimal profile: research and loop removed" sh -c "test ! -e '$TMP/min/avatars/research' && test ! -e '$TMP/min/kernel/loop'"

echo "scaffold install script"
INS="$ROOT/skills/harness-scaffold/scripts/install.sh"
mkdir -p "$TMP/i1"
bash "$INS" "$TMP/i1" > "$TMP/i1.txt" 2>&1; r=$?
if [ $r -eq 0 ] && grep -q '^passed: [0-9]*  failed: 0' "$TMP/i1.txt"; then ok "install into an empty folder: setup and check pass"; else bad "install into an empty folder" "exit $r: $(tail -5 "$TMP/i1.txt")"; fi
mkdir -p "$TMP/i2/.claude" && echo '{"enabledPlugins":{"x@y":true}}' > "$TMP/i2/.claude/settings.json"
bash "$INS" "$TMP/i2" > "$TMP/i2.txt" 2>&1; r=$?
if [ $r -eq 0 ] && grep -q '^passed: [0-9]*  failed: 0' "$TMP/i2.txt"; then ok "install with a plugin-only settings.json passes (cp -n clash)"; else bad "install with a plugin-only settings.json" "exit $r: $(tail -5 "$TMP/i2.txt")"; fi
check "settings merged: existing keys kept" jq -e '.enabledPlugins["x@y"] == true' "$TMP/i2/.claude/settings.json"
check "settings merged: all template hooks added" jq -e '.hooks | has("SessionStart") and has("PreToolUse") and has("PostToolUse") and has("PostToolUseFailure") and has("Stop")' "$TMP/i2/.claude/settings.json"
mkdir -p "$TMP/i3/.claude" && echo '{"hooks":{"Stop":[]}}' > "$TMP/i3/.claude/settings.json" && echo mine > "$TMP/i3/CLAUDE.md"
cp "$TMP/i3/.claude/settings.json" "$TMP/i3.settings"
bash "$INS" "$TMP/i3" > "$TMP/i3.txt" 2>&1; r=$?
check "settings with own hooks are left unchanged" cmp -s "$TMP/i3.settings" "$TMP/i3/.claude/settings.json"
check "existing CLAUDE.md is never overwritten" test "$(cat "$TMP/i3/CLAUDE.md")" = mine
check "manual merges are listed and exit 3 ($r)" sh -c "[ $r -eq 3 ] && grep -q 'CLAUDE.md' '$TMP/i3.txt' && grep -q 'settings.json' '$TMP/i3.txt'"
bash "$INS" "$TMP/no-such-dir" > "$TMP/i4.txt" 2>&1; r=$?
check "missing target fails with WHAT/WHY/FIX ($r)" sh -c "[ $r -eq 1 ] && grep -q '^FIX:' '$TMP/i4.txt'"
check "scaffold skill uses the install script" grep -q 'scripts/install.sh' "$ROOT/skills/harness-scaffold/SKILL.md"

echo "guard adapter (outside Claude Code)"
AD="$ROOT/docs/examples/guard_adapter.py"
gd() { python3 -I -c 'import sys; sys.path.insert(0, sys.argv[1]); from guard_adapter import check_mapped; print(check_mapped(sys.argv[2], sys.argv[3], sys.argv[4])[0])' "$(dirname "$AD")" "$@"; }
check "adapter denies force-push" test "$(gd "$TMP/tpl" shell 'git push --force origin main')" = deny
check "adapter allows ordinary commands" test "$(gd "$TMP/tpl" shell 'ls -la')" = allow
check "adapter asks before a new dependency (work avatar)" test "$(gd "$TMP/tpl" shell 'npm install left-pad')" = ask
check "adapter denies reading .env via a mapped file tool" test "$(gd "$TMP/tpl" read_file "$TMP/tpl/.env")" = deny
check "adapter fails closed without a guard" test "$(gd "$TMP/nowhere" shell 'ls')" = deny
check "adapter fails closed on an unmapped tool" test "$(gd "$TMP/tpl" mystery 'x')" = deny
cp -R "$TMP/tpl" "$TMP/broken" && echo '{not json' > "$TMP/broken/kernel/guardrails.json"
check "adapter fails closed on broken rules" test "$(gd "$TMP/broken" shell 'ls')" = deny
python3 "$AD" "$TMP/tpl" Bash '{"command":"git push -f"}' >/dev/null 2>&1; r=$?
check "adapter CLI exits 2 on deny ($r)" test $r -eq 2

echo "manifests"
check "plugin manifest is JSON with name/version/description" jq -e '.name and .version and .description' "$ROOT/.claude-plugin/plugin.json"
if command -v claude >/dev/null 2>&1; then
  check "plugin manifest valid (claude plugin validate)" claude plugin validate "$ROOT"
else skip "claude plugin validate (claude CLI not installed)"; fi
PV="$(jq -r .version "$ROOT/.claude-plugin/plugin.json")"
MKT="$ROOT/.claude-plugin/marketplace.json"
if [ -f "$MKT" ]; then
  MV="$(jq -r '.plugins[] | select(.name == "avatar-harness-skills") | .version' "$MKT")"
  if [ "$PV" = "$MV" ]; then ok "plugin.json version matches marketplace entry ($PV)"; else bad "plugin.json version matches marketplace entry" "plugin.json=$PV marketplace=$MV"; fi
  check "marketplace entry points at this folder (source ./)" jq -e '.plugins[] | select(.name == "avatar-harness-skills") | .source == "./"' "$MKT"
else bad "marketplace manifest present" "missing $MKT"; fi
CV="$(grep -m1 '^## \[[0-9]' "$ROOT/CHANGELOG.md" 2>/dev/null | sed 's/^## \[\([^]]*\)\].*/\1/')"
if [ "$CV" = "$PV" ]; then ok "CHANGELOG top version matches plugin.json ($PV)"; else bad "CHANGELOG top version matches plugin.json" "changelog=$CV plugin.json=$PV"; fi
check "CONTRIBUTING.md exists and is non-empty" test -s "$ROOT/CONTRIBUTING.md"
check "SECURITY.md exists and is non-empty" test -s "$ROOT/SECURITY.md"

echo "evals"
EV_N=0
for d in "$ROOT"/evals/*/; do
  [ -d "$d" ] || continue
  [ "$(basename "$d")" = results ] && continue  # run output written by claude plugin eval, not a case
  EV_N=$((EV_N + 1)); c="$(basename "$d")"
  check "evals/$c: prompt.md front-matter has max_turns" awk 'NR==1 && $0!="---"{exit 1} NR>1 && $0=="---"{exit !f} /^max_turns: [0-9]+$/{f=1}' "$d/prompt.md"
  GN="$(find "$d/graders" -name '*.md' 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$GN" -ge 2 ]; then ok "evals/$c: has at least two graders ($GN)"; else bad "evals/$c: has at least two graders" "found $GN in $d/graders"; fi
  for g in "$d"graders/*.md; do
    [ -f "$g" ] || continue
    check "evals/$c/$(basename "$g"): has a type" grep -Eq '^type: (regex|tool_used|tool_order|file_exists|llm|baseline)$' "$g"
    if grep -q '^type: tool_used$' "$g"; then
      SK="$(grep -m1 '^input_match:' "$g" | sed 's/.*)?\([A-Za-z0-9_-]*\)".*/\1/')"
      if [ -n "$SK" ] && [ -s "$ROOT/skills/$SK/SKILL.md" ]; then ok "evals/$c: grader skill exists (skills/$SK)"; else bad "evals/$c: grader skill exists" "input_match names '$SK' but skills/$SK/SKILL.md is missing in $g"; fi
    fi
  done
done
if [ "$EV_N" -ge 1 ]; then ok "evals: $EV_N cases found"; else bad "evals: at least one case found"; fi

echo; echo "passed: $PASS  failed: $FAIL  skipped: $SKIP"; [ $FAIL -eq 0 ]
