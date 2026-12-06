# Eval results

Run on 2026-12-06 with `claude plugin eval . --runs 3 -j 2 --max-cost-usd 20` (Claude Code 2.1.337, default
model). Each case ran 3 times with the plugin and 3 times without it (plain Claude), with the same prompt, a limit
of 6 turns and read-only tools (Read, Glob, Grep, Skill). Answers were graded by an LLM judge (Haiku, 2 of 3 votes)
against the case's rubric in `evals/<case>/graders/answer-quality.md`.

## Summary

| | With the plugin | Plain Claude |
|---|---|---|
| Runs that passed the rubric | **15 / 18 (83%)** | 7 / 18 (39%) |
| Runs where the right skill was invoked | 18 / 18 | n/a |
| Average cost per run (API-equivalent) | $0.15 | $0.25 |

By the plugin's own worth-it rule (at least +20 points and no more than 1.5x the cost of plain Claude), it passes:
+44 points at about 0.6x the cost. The whole run cost $7.18 API-equivalent, judge calls included.

## Per case

| Case | Request (abridged) | With the plugin | Plain Claude | Avg cost with / without |
|---|---|---|---|---|
| route-guardrails | block .env reads, keep .env.example readable | 3 / 3 | 1 / 3 | $0.37 / $1.05 |
| route-evals-cost | is my harness worth the extra tokens? | 3 / 3 | 0 / 3 | $0.10 / $0.07 |
| route-avatar | add a bookkeeping persona to my harness | 3 / 3 | 0 / 3 | $0.15 / $0.07 |
| route-verification | the agent says done when tests fail | 3 / 3 | 3 / 3 | $0.09 / $0.07 |
| route-audit | health-check this setup (3 planted gaps) | 3 / 3 | 3 / 3 | $0.11 / $0.13 |
| route-ratchet | same mistake twice: edits to dist/ wiped by build | 0 / 3 | 0 / 3 | $0.10 / $0.09 |

## How to read this

- **Where it helps:** guardrails, evals-cost and avatar. Plain Claude gives general advice; with the plugin the
  answer uses an enforced hook rule with a must-allow test, a two-arm comparison with a keep-or-drop rule, and the
  avatar contract.
- **Where it adds nothing:** verification and audit. Plain Claude already gets these right when the problem is
  spelled out in the prompt.
- **Where it fails:** ratchet. With the plugin the answers propose the right fix (a deny rule on `dist/` with tests
  both ways) but never name which layer failed (context, constraint, verification or planning), which the rubric
  requires and the skill teaches. This is a real gap to fix in the skill.
- **Small sample:** 3 runs per case per arm. Treat differences of one run as noise.

## Changes to the suite before this run

A first run (2026-12-06) used shorter prompts. Three of them asked Claude to inspect files that the empty test
folder does not contain, so both arms failed them for reasons unrelated to the plugin. Those prompts now carry the
needed context (audit: the setup files with three planted gaps; avatar: what the harness contains; ratchet: the
exact failure). Every rubric also says the folder is empty by design and to judge the method, not whether files
were found. The same prompts and rubrics apply to both arms.

## Reproduce

```bash
cd avatar-harness-skills
claude plugin eval . --runs 3 --max-cost-usd 20
```

This uses your own Claude usage. Results and the HTML report go to `evals/results/` (not committed).
