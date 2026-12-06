---
name: harness-evals-cost
description: Use when deciding whether an agent harness, avatar, skill or prompt change is worth it, building an eval set, comparing against plain Claude, measuring token usage per task from Claude Code transcripts, or setting token budgets and caps.
---

# Evals and cost: is the harness worth it?

A harness is only worth keeping if it beats plain Claude on the job **at an acceptable cost**. Tests check that the
harness works; evals check that it helps.

## Eval set (per domain)
- 20–50 tasks from **real failures and real work**, ranked by impact. Start with 10 if that is all you have.
- Unambiguous: two experts would agree on pass/fail; write the expected answer.
- Balanced: cases where a behaviour should happen and where it should not (else the harness drifts to over-blocking).
- Format, one per line in `evals.jsonl`:
  `{"id":"q01","question":"…","expected":"…","checks":[{"type":"number","value":1234.5,"tolerance":1},{"type":"cites"}]}`
- Keep evals built from private data (tax returns, client files) outside the repo.

## Run it (two arms, same questions)
| Arm | How |
|---|---|
| Plain | `cd "$(mktemp -d)" && claude -p "<question>" --output-format json` (no project CLAUDE.md, no hooks) |
| Harness | `cd <project> && claude -p "<question>" --output-format json` with the domain active |
Each JSON result carries `result`, `usage` and `total_cost_usd` (an API-equivalent figure even on a subscription).
Grade deterministic checks first (numbers within tolerance, required citations, required sections); use a cheap model
judge (`--model haiku`) with a rubric and an "unknown" option only for open answers. Read the transcripts of failures.
Plugins can use `claude plugin eval`, which adds a no-plugin baseline arm automatically.

## Worth-it rule (decide before running)
`keep = (harness_score − plain_score ≥ margin) AND (harness_tokens ≤ ratio × plain_tokens)`, over ≥ 10 answered tasks.
Default margin +20 points (0–100), ratio 1.5×. Fail ⇒ rework the knowledge/tools or drop the domain.
Ignore differences under ~6 points (infrastructure noise). Report pass^k when consistency matters.

## Changing the harness
One targeted change at a time → cheap slice first → full set → keep only if it wins across trials and nothing
regresses → re-run in a fresh session. Re-run the whole set on every model change.

## Measuring cost (`scripts/session_cost.py`, stdlib Python)
```bash
S="<this skill's base directory>/scripts/session_cost.py"
python3 "$S" measure ~/.claude/projects/<encoded-project>/<session>.jsonl --avatar work --task F-12 --log .harness/cost/work.jsonl
python3 "$S" report .harness/cost/work.jsonl          # p50 / p80 / suggested cap per avatar
python3 "$S" check <transcript.jsonl> --cap 133000    # exit 0 ok, 1 warn (≥80%), 2 cap reached
```
It sums `message.usage` (input, output, cache write, cache read) per unique assistant message. It never assumes
prices; pass `--pricing prices.json` if you want a dollar estimate.
On a subscription the budget unit is **tokens / share of the usage limit**; dollars are only an estimate.

## Budgets
1. **Measure first**: log every task for ~2 weeks, warnings only.
2. **Cap**: per domain, cap = 1.5 × p80 tokens per task (the `report` suggestion). Warn at 80%; at 100% stop new work
   but still allow writing the progress checkpoint.
3. Also cap: steps/turns, tool calls, wall-clock, and identical repeated calls (hand back after 3).

## Cheapest levers first
Fewer always-loaded tools (lazy MCP) · short root file · offload big tool output to files · code for data work ·
cache-stable prompts (don't switch tools/models mid-session) · cheap model for extraction/verification via subagents ·
one agent unless the work truly parallelises (multi-agent ≈ 15× the tokens of a plain chat). A fresh session in a harnessed repo can spend ~30k tokens just
loading context: measure your own baseline overhead.
