# Eval results

Run on 2026-12-06 with `claude plugin eval . --runs 3 -j 2 --judge-model sonnet` (Claude Code 2.1.337, default
model). Each case ran 3 times with the plugin and 3 times without it (plain Claude): same prompt, at most 6 turns,
read-only tools (Read, Glob, Grep, Skill), an empty working folder. A Sonnet judge (2 of 3 votes) graded each
answer against the case's rubric in `evals/<case>/graders/answer-quality.md`.

## Summary

| | With the plugin | Plain Claude |
|---|---|---|
| Runs that passed the rubric | **18 / 18 (100%)** | 6 / 18 (33%) |
| Runs where the right skill was invoked | 18 / 18 | n/a |
| Average cost per run (API-equivalent) | $0.19 | $0.25 |
| Average cost per correct answer | **$0.19** | $0.75 |

By the plugin's own worth-it rule (at least +20 points and no more than 1.5x the cost of plain Claude), it passes:
+67 points at 0.75x the cost per run. The whole run cost $7.84 API-equivalent, judge calls included.

## Cost matrix

Cost is the API-equivalent dollar figure Claude Code reports per run: input, output, cache-write and cache-read
tokens weighted by list price. On a Pro or Max subscription it is a measure of usage, not a charge.

| Case | Passed (with / without) | Cost per run (with / without) | Cost per correct answer (with / without) | Turns (with / without) | Seconds (with / without) |
|---|---|---|---|---|---|
| guardrails | 3 / 1 | $0.52 / $1.01 | **$0.52 / $3.02** | 5.0 / 6.3 | 128 / 41 |
| evals-cost | 3 / 0 | $0.11 / $0.08 | **$0.11 / none correct** | 5.3 / 4.3 | 15 / 14 |
| avatar | 3 / 0 | $0.15 / $0.11 | **$0.15 / none correct** | 4.7 / 4.0 | 32 / 22 |
| ratchet | 3 / 0 | $0.11 / $0.09 | **$0.11 / none correct** | 5.3 / 5.0 | 18 / 18 |
| audit | 3 / 2 | $0.14 / $0.13 | $0.14 / $0.20 | 3.0 / 1.0 | 29 / 37 |
| verification | 3 / 3 | $0.10 / $0.08 | $0.10 / $0.08 | 3.7 / 2.3 | 16 / 14 |
| **All** | **18 / 6** | **$0.19 / $0.25** | **$0.19 / $0.75** | 4.5 / 3.8 | 40 / 24 |

What the matrix says:
- **Per correct answer the plugin is about 4x cheaper.** A cheap wrong answer saves nothing; that is the number that
  matters.
- **Per run it is 25% cheaper overall**, almost all from guardrails, where plain Claude explores and writes a hook
  from scratch. On the other five cases the plugin costs a few cents more per run: loading a skill adds tokens.
- **It is slower.** About 0.7 more turns and 16 more seconds per run on average, mostly in guardrails (128 s against
  41 s), where it writes a fuller answer.
- Raw token counts are not shown: the eval runner reports dollars, not tokens, unless traces are kept
  (`--keep-temp`). Dollars already weight tokens by price, which raw totals do not (a cache read costs about a
  tenth of a fresh input token).

## How to read this

- **Where it helps:** guardrails, evals-cost, avatar and ratchet. Plain Claude gives sound general advice but misses
  the specific method: a hook rule with a must-allow test, a two-arm comparison with a keep-or-drop rule, the avatar
  contract, naming the failed layer before fixing it.
- **Where it adds little:** verification and audit. Plain Claude already gets these right when the problem is
  spelled out in the prompt.
- **Small sample:** 3 runs per case per arm. A diagnostic ratchet run with the same judge gave plain Claude 2 of 3,
  this run 0 of 3, so treat single-case differences of one or two runs as noise. The overall gap (18 against 6) is
  the more reliable signal.

## History of this suite

1. First run, cheap judge (Haiku): 15 of 18 with the plugin, 7 of 18 without. Three prompts asked Claude to inspect
   files the empty test folder does not contain, so both arms failed them for reasons unrelated to the plugin.
2. Those prompts now carry the context they need, and every rubric says the folder is empty by design.
3. Reading the answers the Haiku judge failed showed several that met every required item. A diagnostic re-grade
   with Sonnet agreed, so this suite now uses `--judge-model sonnet` for both arms.
4. The ratchet skill gained a required report shape (`Evidence / Layer / Fix / Tests / Record`) after the first runs
   showed answers that gave the right fix without naming the failed layer.

The same prompts, rubrics and judge apply to both arms in every run.

## Reproduce

```bash
cd avatar-harness-skills
claude plugin eval . --runs 3 --judge-model sonnet --max-cost-usd 20
```

This uses your own Claude usage. Results and the HTML report go to `evals/results/` (not committed).
