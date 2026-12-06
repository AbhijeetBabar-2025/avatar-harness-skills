---
name: harness-engineering
description: Use when designing, reviewing or improving an agent harness (CLAUDE.md/AGENTS.md, hooks, guardrails, skills, state files, verification, evals, cost limits) on Claude Code, when an agent keeps making the same mistake, or when the user asks how to make agents reliable, safe or cheaper. Routes to the focused harness-* skills.
---

# Harness engineering

**Agent = model + harness.** The same model scores 68–88% depending on the harness around it. This skill
gives the design method; the full guide with sources is `docs/HARNESS-ENGINEERING-PRACTICES.md` in this
plugin (two folders up from this skill). Read its §0 and §14 when designing from scratch.

## Route by task
| The user wants to… | Use |
|---|---|
| Install a working harness with guardrails, avatars and gates | `harness-scaffold` |
| Add or tighten a rule, block a command, protect secrets | `harness-guardrails` |
| Stop the agent claiming "done" when it isn't | `harness-verification` |
| Know if the harness is worth it, or cap token use | `harness-evals-cost` |
| Add a new domain role (accounting, research, ops…) | `harness-avatar` |
| Fix a repeated agent mistake permanently | `harness-ratchet` |
| Check an existing setup against good practice | `harness-audit` |

## Design method (new harness)
1. **Name the job and the evidence.** What does "done" mean, and which command proves it? No command, no harness yet.
2. **Write the root file as a router** (≤ 100 lines): what the system is, hard rules with a why, the session
   lifecycle, verification commands, a map to deeper docs. Every line traces to a failure or a hard constraint.
3. **Enforce the floor in hooks**, not prose: PreToolUse deny/ask rules, failing closed. Protect the guard's own files.
4. **Put state in files**: feature list (behaviour, verification, state, evidence; WIP = 1), progress log, decisions.
5. **Gate done**: only a script sets `passing`; a Stop hook blocks while the active check fails.
6. **Observe**: one redacted JSONL line per tool call; per-task token cost.
7. **Prove it**: a frozen eval set with a no-harness baseline arm; keep the harness only if it wins at acceptable cost.
8. **Ratchet**: every new failure → classify (context, constraint, verification, planning) → smallest fix at the
   owning layer → test both ways → fresh-session rerun.

## Ten rules to hold the line
1. Fix the harness before blaming the model.
2. Every failure becomes a permanent fix, never a one-off correction.
3. Enforce in code; prose rules are wishes.
4. Pair guides (instructions, skills) with sensors (tests, hooks, linters).
5. Keep always-loaded context small; load the rest on demand.
6. Never trust self-grading; a gate or a separate checker decides done.
7. State lives in files, not in the conversation.
8. Test the harness itself, both ways (must block, must allow).
9. Prove it is worth it: evals vs a plain baseline, cost per accepted outcome.
10. Every component encodes an assumption that will expire: give it a reason and an expiry; prune.

## Red flags in a review
- Root file > 100 lines, or rules with no why · security rules only in prose · no PreToolUse hook
- "Done" decided by the agent's own message · no feature list or progress file
- Many overlapping tools or MCP servers loaded up front · reviewer agents added "to be safe" with no eval
- No eval set, no baseline arm, no cost numbers · harness changes shipped without re-running evals
- Multi-agent chains with more than 4 handoffs · memory written without review or sources
