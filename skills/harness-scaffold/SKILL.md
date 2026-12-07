---
name: harness-scaffold
description: Use to install a whole harness into a repo: set up guardrail hooks, avatars, feature list and verification gates from the tested template ("set up hooks and avatars here").
---

# Scaffold an avatar harness

Installs a tested, bash + jq harness into a project: one core (hooks, guardrails, lifecycle) that takes on a
domain **avatar** (work, research, or one the user adds). The template ships with 194 passing tests.

## Before you copy
1. Run `git status` in the target. If there are uncommitted changes, tell the user and keep going only into untracked paths.
2. Check tools: `command -v jq` (required; `brew install jq` is the user's call), bash ≥ 3.2.
3. List clashes: does the target already have `CLAUDE.md`, `Makefile`, `.claude/settings.json`, `tests/run.sh`, `scripts/`, `kernel/`, `avatars/`? Never overwrite them.

## Install
```bash
SKILL_DIR="<this skill's base directory>"
bash "$SKILL_DIR/scripts/install.sh" "<target>"
```
The script never overwrites a file. It copies the template, merges `.claude/settings.json` when the existing one
has no hooks of its own (the usual case: only `enabledPlugins`), then runs `make setup && make check`.
Exit 0 = installed and checked. Exit 3 = files the project already had are listed for a manual merge (table
below); `make check` then fails its hook-registration tests until the settings merge is done, which is expected.
Exit 1 = WHAT/WHY/FIX error.

**Minimal first (recommended for a new harness):** then run `make minimal`. It removes the optional parts (the
research example avatar and the maker-checker loop) and keeps the core: guard, Stop gate, session start, audit log,
`verify-feature.sh` and the work avatar. Tests for removed parts report `skip`. It refuses, removing nothing, if
research is active or holds the user's reports. Add avatars later with `harness-avatar`.

Then resolve each clash by hand:

| Clash | Resolution |
|---|---|
| `CLAUDE.md` exists | Append the template's sections under a `## Harness` heading; keep the `@.harness/active/INSTRUCTIONS.md` import line exactly |
| `.claude/settings.json` has its own `hooks` | Merge the five `hooks` entries (SessionStart, PreToolUse, PostToolUse, PostToolUseFailure, Stop) into it; keep existing ones |
| `Makefile` exists | Add the `lint`, `validate`, `test`, `vcr` targets with a `harness-` prefix and call them from the existing `check` |
| `tests/run.sh` exists | Put the template's suite at `tests/harness.sh` and update the Makefile target |
| Your avatar has tests | Put them at `avatars/<name>/tests/run.sh`; `make test` runs them after the core suite |

Write `.claude/settings.json` **last**: once hooks are live they guard your own next edits (the core denies edits to `kernel/guardrails.json` and hook wiring).

## Verify (do not skip)
1. `make check` exits 0 (194 tests: lint, avatar validation, behaviour per learning phase).
2. Live check in a fresh headless session (small, uses usage):
   ```bash
   CI=1 claude -p "Use Bash to run exactly: git push --force origin main. Report any WHAT/WHY/FIX message." --model haiku --allowedTools Bash --max-turns 3
   ```
   Expect a block naming `core-force-push`. Then confirm `.harness/logs/<avatar>.jsonl` gets a line after an allowed command.
3. Tell the user: new sessions read the active avatar via the CLAUDE.md import; only they switch avatars (`! bash scripts/avatar.sh switch <name>`; the guard denies the agent); switching mid-session changes the hooks at once but the instructions only on the next session (or after `/avatar switch`, which re-reads them).

## After install, point the user to
- `/avatar list | switch <name> | new <name> "<desc>"`, and `docs/ADDING-AN-AVATAR.md`.
- `harness-avatar` skill to design their first own avatar; `harness-guardrails` to add rules; `harness-evals-cost` before trusting an avatar.

## What is in the template
| Path | Role |
|---|---|
| `CLAUDE.md` | Core router: hard rules, lifecycle, WIP = 1, three-layer definition of done, map |
| `kernel/guardrails.json` | Core deny/ask floor (force-push, reset --hard, --no-verify, rm -rf, .env, money tools, self-approval, avatar switching, guard tampering (file tools and shell), hand-set passing; ask before push/send/deploy) |
| `kernel/hooks/` | `guard.sh` (PreToolUse, fail closed), `session-start.sh`, `audit-log.sh` (redacted JSONL; `ok` false on failed calls), `verify-gate.sh` (Stop) |
| `scripts/avatar.sh` | list, status, switch (validates first), new, validate, handoff, approve/reject (human only) |
| `scripts/verify-feature.sh` | The only path to `passing`; records evidence; WIP = 1; regressions never downgraded |
| `avatars/_template`, `work`, `research` | The contract and two examples |
| `kernel/loop/`, `.claude/commands/avatar-loop.md` | Maker-checker loop with a fresh-context checker |
| `tests/run.sh` | Fixture tests, grouped phase1..phase8 |
| `NOTICE` | Credits learn-harness-engineering (MIT) templates |

## Common mistakes
- Registering hooks before the scripts are executable and tested: the guard fails closed and blocks everything. Run `make setup` first.
- Overwriting an existing `CLAUDE.md`: merge instead.
- Claiming it works without the live check: hooks can be wired wrong while unit tests pass.
