# avatar-harness-skills

Claude Code skills for building local agent harnesses: one core (hooks, guardrails, lifecycle) that takes on
switchable domain **avatars** (work, research, taxes, your own), with a verify gate, a way to check whether the
harness is worth it against plain Claude, and a token meter. The guardrails ship with tests that run in both
directions (what must be blocked is blocked, what must be allowed is allowed) and cost zero tokens.

## What makes it different
- **Tested guardrails, both ways.** The template has 117 tests. They run without a model and spend zero tokens.
- **A verify gate.** A Stop hook runs the active feature's check and sends the agent back to work once if it fails.
  A guard rule blocks Edit and Write tools from marking a feature passing by hand; `verify-feature.sh`, which runs the
  check, is the intended path.
- **A worth-it rule.** Evals compare the harness with plain Claude, and the rule says when the harness is not
  earning its cost.
- **A token meter.** It reads Claude Code transcripts and reports what a session spent.
- **Avatars cannot loosen the core floor.** A domain avatar can add rules but cannot weaken the core guardrails.
- **A sourced guide.** [`docs/HARNESS-ENGINEERING-PRACTICES.md`](docs/HARNESS-ENGINEERING-PRACTICES.md) cites its
  sources (section 15).

Tested on Claude Code 2.1.337, macOS (Bash 3.2) and Debian (Bash 5.2). Needs bash, jq, python3 and make.

## Quick start
1. **Install.** Inside Claude Code, add the marketplace from GitHub, then install the plugin:
   ```bash
   /plugin marketplace add AbhijeetBabar-2025/avatar-harness-skills
   /plugin install avatar-harness-skills@inhouse-skills
   ```
   From a local checkout, use `/plugin marketplace add <path-to-checkout>` instead. To try it without installing:
   `claude --plugin-dir <path-to-checkout>/avatar-harness-skills`.
   Restart the session; skills appear as `avatar-harness-skills:<skill>`.
2. **Scaffold.** Ask Claude to "set up hooks and avatars here". Run `make minimal` afterwards to keep only the core
   (guard, Stop gate, work avatar) and add parts as you need them. The `harness-scaffold` skill installs the tested
   template into your project and runs `make setup`.
3. **Check.** Run `make check` in your project to run the template's tests.

See also [CHANGELOG](CHANGELOG.md), [CONTRIBUTING](CONTRIBUTING.md) and [SECURITY](SECURITY.md).

## Skills
| Skill | Use when |
|---|---|
| `harness-engineering` | Designing or reviewing any harness; routes to the others |
| `harness-scaffold` | Installing the tested avatar harness template into a project (117 tests) |
| `harness-guardrails` | Adding/testing deny and ask rules, protecting secrets, money and the guard itself |
| `harness-verification` | Feature lists, pass-state gate, Stop-hook gate, maker-checker loop, clock-in/out |
| `harness-evals-cost` | Is it worth it? Eval sets, baseline arm, worth-it rule, token meter and caps |
| `harness-avatar` | Designing, adding, switching a domain avatar |
| `harness-ratchet` | Turning a repeated agent mistake into a permanent, tested fix |
| `harness-audit` | Scoring an existing setup (read-only script + review steps) |

## Tools included
- `skills/harness-scaffold/template/`: bash + jq harness (guard, stop gate, pass-state gate, audit log, avatars, loop templates).
- `skills/harness-evals-cost/scripts/session_cost.py`: token meter from Claude Code transcripts (stdlib Python 3.9+).
- `skills/harness-audit/scripts/audit.sh`: deterministic harness audit (bash + jq).

## Read
[`docs/HARNESS-ENGINEERING-PRACTICES.md`](docs/HARNESS-ENGINEERING-PRACTICES.md): the field guide (ten rules,
improvement loop, instructions, tools, guardrails, state, verification, evals, cost, orchestration, observability,
maintenance, lessons from building the avatar harness, production checklist, 31 sources).

[`docs/USING-THE-GUARD-ELSEWHERE.md`](docs/USING-THE-GUARD-ELSEWHERE.md): the guard's JSON contract, so a custom
agent loop (Python, LangGraph, any SDK) can use the same rules, with a stdlib adapter in `docs/examples/`.

## Compatibility and limits
- Tested with Claude Code 2.1.337 on macOS (Bash 3.2, BSD tools) and Debian (Bash 5.2, GNU tools). Needs bash, jq,
  python3 (cost meter) and make. Windows is untested (use WSL).
- The guard matches tool names and command text with regular expressions. That is a strong floor against an agent's
  mistakes, **not a security boundary**. Tested: `sh -c '…'`, scripts written in the same command, and `.env` reads from
  `python -c` or `node -e` are blocked, and so is a shell rewrite that marks a feature passing. A command run through
  a variable or `eval` (`g=git; $g push --force`) cannot be read, so the guard asks you instead of guessing. The
  template turns on Claude Code's sandbox (`sandbox.enabled` in `.claude/settings.json`) for filesystem and network
  isolation; where the sandbox cannot start, Claude Code warns and runs without it.
- The audit is a heuristic scan; the tests and a live check prove behaviour.
- Hook input/output formats follow Claude Code's hook API; re-run `make check` and the live check after upgrading
  Claude Code.

## Evals
The `evals/` folder holds six routing cases for `claude plugin eval`, one per skill that is most often confused
(guardrails, verification, evals-cost, audit, avatar, ratchet). Each case has a prompt, a grader that checks the
skill was invoked, and an `llm` rubric for the key method. Run them from the `avatar-harness-skills/` folder:

```bash
claude plugin eval . --runs 3 --judge-model sonnet --max-cost-usd <n>
```

It adds a no-plugin baseline arm automatically. A run uses the runner's Claude usage, so set a cost cap.
`make check` only checks the case files and spends nothing.

### Results (2026-12-06, 3 runs per case per arm, Sonnet judge)

| | With the plugin | Plain Claude |
|---|---|---|
| Answers that passed the rubric | **18 / 18** | 6 / 18 |
| Cost per run (API-equivalent) | $0.19 | $0.25 |
| Cost per correct answer | **$0.19** | $0.75 |
| Turns / seconds per run | 4.5 / 40 | 3.8 / 24 |

Cost per case (with / without the plugin):

| Case | Passed | Cost per run | Cost per correct answer |
|---|---|---|---|
| guardrails | 3 / 1 | $0.52 / $1.01 | $0.52 / $3.02 |
| evals-cost | 3 / 0 | $0.11 / $0.08 | $0.11 / none correct |
| avatar | 3 / 0 | $0.15 / $0.11 | $0.15 / none correct |
| ratchet | 3 / 0 | $0.11 / $0.09 | $0.11 / none correct |
| audit | 3 / 2 | $0.14 / $0.13 | $0.14 / $0.20 |
| verification | 3 / 3 | $0.10 / $0.08 | $0.10 / $0.08 |

Per correct answer the plugin is about 4x cheaper; per run it is 25% cheaper overall but a few cents dearer on five
of six cases (loading a skill adds tokens), and it is slower. It helps most where a specific method matters
(guardrails, evals-cost, avatar, ratchet) and little on verification and audit. Three runs per case is a small
sample. Method, caveats and the history of the suite: [`evals/RESULTS.md`](evals/RESULTS.md).

## Develop
`make check` runs lint and the zero-token test suite (skills format, cost meter, audit, the scaffold template's own
117 tests, manifest validation). Requirements: bash, jq, python3 and make (Claude Code optional, for manifest validation).

Licence: Apache-2.0 (see `LICENSE`); third-party credits in `NOTICE`.
