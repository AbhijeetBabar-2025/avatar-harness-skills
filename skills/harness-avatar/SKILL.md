---
name: harness-avatar
description: Use to add or change one domain role (avatar such as accounting, research, taxes) inside a harness that is already installed, or to switch between avatars.
---

# Avatars: one core, many roles

The core (hooks, floor rules, lifecycle) never changes per domain. An **avatar** fills fixed seams; switching
repoints `.harness/active` and the hooks follow on the next tool call. Install the core with `harness-scaffold` first.

## The contract (`avatars/<name>/`)
| File | Holds | Rules |
|---|---|---|
| `avatar.json` | name (= folder), description, `extends: "kernel"`, skills, verify command | validated on switch |
| `INSTRUCTIONS.md` | role, what to read first, domain rules with why + expiry, definition of done, handoff rule | ≤ 150 lines; detail in `docs/` or `knowledge/` |
| `guardrails.json` | extra `deny` / `ask` rules | no `allow`; ids not `core-*`; what/why/fix on each |
| `feature_list.json` | the domain's work items with verification commands | WIP = 1; `passing` only via the gate |
| `progress.md` | Current State, done, next | updated at clock-out |
| `verify.sh` | the domain's definition of evidence; exit 0 = done | prints WHAT/WHY/FIX on failure |
| `knowledge/INDEX.md` (+ topics) | baseline domain facts, each with `[src: …, as of YYYY-MM-DD]` | index ≤ 60 lines, topics on demand |
| `evals.jsonl` | 10–50 questions with expected answers | private-data evals stay outside the repo |

## Designing a new avatar (interview, then build)
1. **Job**: what decisions or outputs does this role produce? What is the evidence one is correct?
2. **Data and risk**: what data does it touch (PII, money, credentials)? Which leg of the lethal trifecta
   (private data, untrusted content, outbound channel) can it drop? Default: drop outbound.
3. **Tools**: which skills/MCP/CLIs, and nothing else. Name forbidden actions explicitly (file, trade, pay, send).
4. **Baseline setup**: knowledge pack (sourced facts the model can't know: your rules, your data locations, current-year
   figures) + connectors (live data). This is what makes answers domain-specific.
5. **Evidence**: write `verify.sh` and 10 eval questions before the instructions.
6. **Worth it**: run `harness-evals-cost`; keep the avatar only if it beats plain Claude by the agreed margin.

## Commands
```bash
bash scripts/avatar.sh new accounting "Bookkeeping and reconciliation; read-only on money"
bash scripts/avatar.sh validate accounting
! bash scripts/avatar.sh switch accounting      # the human runs this; the agent is denied
bash scripts/avatar.sh handoff research work "<brief>"   # cross-avatar request, pending human approval
! bash scripts/avatar.sh approve .harness/handoffs/<file>.md   # the human runs this; the agent is denied
make check
```
After the human switches mid-session, re-read the new avatar's INSTRUCTIONS/progress/feature list (`/avatar switch`
tells the human what to run, then does this); the CLAUDE.md import refreshes on the next session.

## Example avatar rules
| Avatar | Extra deny | Extra ask | Evidence |
|---|---|---|---|
| work | deleting the target repo | PRs, new dependencies | target's `make check` |
| research | broker order endpoints, messaging, writes outside its folder | paid data | report dated, sourced, disclaimed, raw data saved |
| taxes | all web except the tax authority, curl/wget, upload/message tools, writing vault files into the repo | — | every worksheet line traced to a form; last year's return as eval |
| accounting | payment and bank-write tools | posting journal entries | reconciliation balances to statements |

## Updating
One file at a time, `avatar.sh validate <name>` after each. Tightening is always allowed; to relax, delete the avatar
rule (core rules cannot be relaxed). Review monthly: remove rules whose expiry passed; re-run the eval after changes.
