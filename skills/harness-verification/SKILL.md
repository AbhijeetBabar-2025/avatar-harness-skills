---
name: harness-verification
description: Use when an agent claims work is done while it is broken, when setting up feature lists, definition of done, Stop-hook gates, pass-state gating, maker-checker loops or session clock-in/clock-out in a Claude Code harness.
---

# Verification gates

Agents "reliably skew positive when grading their own work." Done is decided by a check or a separate checker,
never by the agent's message.

## The pieces
| Piece | Rule |
|---|---|
| Feature list | `{id, behavior, verification, state, evidence[]}`; states `not_started → active → passing \| blocked`; **WIP = 1**; one feature fits one session |
| Three-layer done | static (lint, types, syntax) → behaviour (the feature's own command) → system (full suite) |
| Pass-state gate | Only a script (`verify-feature.sh <list> <id>`) sets `passing`, after running the command, and records evidence `{at, commit, command, output tail}`. A guard rule denies hand-editing `state` to `passing` |
| Regressions | A failing check on a `passing` feature is reported as REGRESSION; never silently downgraded |
| Stop gate | Stop hook runs the active feature's check; on failure returns `{"decision":"block","reason":"WHAT/WHY/FIX + last 25 lines"}`. Honour `stop_hook_active` so it blocks once, never traps; the agent can mark the feature `blocked` with a reason |
| Clean state | At session end: lint and suite pass, progress updated, feature states true, no stray debug files, decisions recorded |

## Rules that make checks honest
- A check counts only if it **fails on the pre-change code**; write it first.
- Any edit voids prior verdicts: re-run before claiming done.
- "Success is silent, failures are verbose": pass = one line; fail = what, why, fix, output tail.
- Verify against the real system (run the app, call the endpoint, open the file), not the agent's summary.
- Don't over-trust agent-written tests; read them.

## Maker-checker loop (when a deterministic check is not enough)
1. Agree "done" up front: goal file with acceptance criteria that are commands, scope (fair game / hands off),
   stop conditions (max rounds, no progress for 2 rounds, human needed), budget.
2. Maker works; checker is a **subagent with a fresh context** that gets the goal and the diff, not the maker's
   reasoning, runs the gate script and full suite, and ends with `VERDICT: pass | fail | minor-issues`.
3. Log each round to a loop-state file. Stop on pass + gate PASSING, or on a stop condition.
Reviewer agents cost tokens and can lower success (one study: −8%); add one only where no deterministic check exists,
and measure it with `harness-evals-cost`.

## Session lifecycle
- **Clock in**: read progress + feature list (a SessionStart hook prints them), run the suite, confirm green.
- **Work**: one feature `active`; no "while I'm here" refactors.
- **Clock out**: update progress (Current State, next steps), decisions, clean-state checklist. Near the context limit,
  stop and checkpoint instead of rushing.

Templates for all of this ship in the `harness-scaffold` skill (`scripts/verify-feature.sh`, `kernel/hooks/verify-gate.sh`,
`kernel/loop/*`, `kernel/clean-state-checklist.md`).
