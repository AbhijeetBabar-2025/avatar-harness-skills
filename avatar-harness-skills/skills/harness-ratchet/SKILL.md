---
name: harness-ratchet
description: Use when an agent repeats a mistake or ignores a CLAUDE.md rule ("it keeps doing X", "make sure it never happens again"): root-cause it and turn it into a permanent, tested harness fix.
---

# Ratchet: every failure becomes a permanent fix

One-off corrections are forgotten next session. Fix the harness so the error class cannot recur, and prove it.

## Steps
1. **Capture evidence**: the exact tool call, output or transcript lines. No evidence, no fix.
2. **Classify the layer that failed**:
   | Layer | Symptom | Fix belongs in |
   |---|---|---|
   | Context | didn't know (wrong API, invented path, missed a convention) | root-file line, routing doc, skill, knowledge file, reminder in tool output |
   | Constraint | did something forbidden | hook deny/ask rule, permission, sandbox, lint rule |
   | Verification | claimed done while broken | test, Stop gate, pass-state gate, evaluator |
   | Planning | drifted, looped, under-scoped | feature list, milestones, WIP = 1, loop caps, stop conditions |
3. **Pick the strongest owner you can afford**: prose line → routing doc/skill → reviewer → typed tool/script →
   lint/test/hook. If it already happened twice, skip prose and go to a check.
4. **Make the smallest fix**, and fix the siblings (the same mistake elsewhere), not just the named line.
5. **Test both ways**: a case that must now be caught, and a similar legitimate case that must still pass.
6. **Re-run in a fresh session** (never the one that made the fix): `CI=1 claude -p "<task that failed>" …`.
7. **Record it** in DECISIONS.md (or the rule's `why`): failure evidence, root cause, fix, expiry or review date.
   If you decided *not* to add a rule, note why (a `declined` entry) so it isn't re-proposed.

## Report (always use this shape, even when you can't make the fix yet)
State the classification out loud: the layer decides where the fix goes, so a reader must be able to check it.
```
Evidence: <the exact call or transcript line>
Layer: <Context | Constraint | Verification | Planning>, because <one line>
Fix: <the check, where it lives, its WHAT/WHY/FIX message>
Tests: must catch <case>; must still allow <similar legitimate case>
Record: <DECISIONS.md entry or rule `why`, review date>; re-run <task> in a fresh session
```
If files are missing, give the report as a plan and say what you need to apply it.

## Guardrails on the ratchet itself
- Never weaken a test, grader or permission to make a failure disappear.
- Rules earned from real failures only; don't brainstorm rules up front.
- One change at a time; if an eval set exists, keep the change only if it wins and nothing regresses.
- Every rule gets an expiry or review date; prune rules that no longer fire or that newer models don't need.
- Prose that keeps failing must be promoted to a check: prose is the weakest control.
