---
name: harness-audit
description: Use when the user asks to audit, review, score or health-check a project's Claude Code agent setup (CLAUDE.md, hooks, guardrails, state files, tests, evals, cost tracking), or before running agents unattended on a repo.
---

# Harness audit

## Run the audit script
```bash
bash "<this skill's base directory>/scripts/audit.sh" <project-dir>
```
Read-only and **heuristic**: it searches files, hook registrations and rule text, so a PASS means a control appears
to exist, not that it works (the reading steps below and the harness's tests prove that). Prints PASS / WARN / FAIL per area (instructions, guardrails, state, verification, observability,
evals, cost) with a FIX for each; exits 1 if any **critical** item fails (no root file, no verification command,
no PreToolUse guard, no force-push rule, no secrets rule).

## Then check by reading (the script can't judge these)
1. **Root file quality**: opens with what the system is; ≤ 100 lines; each rule has a why; it routes, not dumps.
2. **Rules are real**: for each "never" in the root file, find the hook rule that enforces it. List orphans.
3. **Guard tests exist both ways**: must-block and must-allow cases, fail-closed case. Run the suite.
4. **Done is gated**: try to find a path where the agent can mark work complete without a check.
5. **Secrets and money**: `.env`/keys denied, `.env.example` allowed, money/filing/messaging tools denied or ask.
6. **State is current**: progress file's Current State matches git log and the feature list.
7. **Cost**: is there any per-task token number? If not, measure one session with `harness-evals-cost`.
8. **Evals**: is there a frozen task set and a baseline arm? Has the harness been shown to help?
9. **Live check** (asks the user first; uses a little usage): one headless session that triggers a deny.

## Report format
| Area | Status | Evidence | Fix (smallest first) |
|---|---|---|---|
End with the three highest-impact fixes, each mapped to a skill: `harness-guardrails`, `harness-verification`,
`harness-evals-cost`, `harness-ratchet`, or `harness-scaffold` for a missing core.
Report facts only: what you ran, what it printed, what you read. Don't change the project during an audit.
