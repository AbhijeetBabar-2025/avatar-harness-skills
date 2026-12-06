# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Claude Code plugin (`avatar-harness-skills`) with eight skills for building local agent harnesses. The repo root is
the plugin root (`.claude-plugin/plugin.json`) and also its own marketplace (`.claude-plugin/marketplace.json`, `source: "./"`).
Content is mostly Markdown skills plus a bash + jq harness template; the only runtime tools are bash, jq, python3 (stdlib) and make.

## Commands

- `make check`: lint + full test suite. Must pass for every change. Zero tokens, no network. CI runs this on ubuntu and macos.
- `make lint`: `bash -n` on every `.sh` under `skills/` and `tests/`, plus `py_compile` of the two Python scripts.
- `make test` / `bash tests/run.sh`: the plugin test suite. It has no per-group filter; it runs everything.
- Template tests alone: copy `skills/harness-scaffold/template` to a temp dir, then `make setup && make check` there.
  A single group: `bash tests/run.sh phase4` inside that copy (groups `phase1`..`phase8`). Never run `make setup` inside
  the repo's template folder itself: it creates `.harness/` state.
- Evals (costs real usage, so ask first): `claude plugin eval . --runs 3 --judge-model sonnet --max-cost-usd <n>`.
  `make check` only validates the eval case files.

## Architecture

- `skills/<name>/SKILL.md`: `harness-engineering` is the router; the others (`scaffold`, `guardrails`, `verification`,
  `evals-cost`, `avatar`, `ratchet`, `audit`) are focused skills. Tests enforce: front-matter `name` equals the folder name,
  `description` starts with `Use when` or `Use to`, and the file is under 200 lines.
- `skills/harness-scaffold/template/`: the product, a complete harness that the scaffold skill copies into a user's project.
  It has its own `Makefile`, `tests/run.sh` and `CLAUDE.md`. That `CLAUDE.md` is template content for end users, not
  instructions for this repo. Key design (see `template/kernel/ARCHITECTURE.md`):
  - `kernel/` is the fixed core: hooks (`guard.sh` PreToolUse, `verify-gate.sh` Stop, `session-start.sh`, `audit-log.sh`)
    wired in `template/.claude/settings.json`, and the core floor in `kernel/guardrails.json`.
  - `avatars/<name>/` fill four seams: `INSTRUCTIONS.md`, `guardrails.json` (deny/ask only, can tighten but never loosen
    the core), `feature_list.json` + `progress.md`, and `verify.sh`. `.harness/active` is a symlink to the active avatar.
  - Only `scripts/verify-feature.sh` may set a feature to `passing`; the guard blocks doing it by hand.
  - Must stay Bash 3.2 + BSD-tool compatible (macOS); use the portable sed helper in the template tests, not `sed -i`.
  - `make minimal` removes the optional parts (research avatar, `kernel/loop/`); tests for them must skip, not fail.
- `skills/harness-evals-cost/scripts/session_cost.py`: token meter over Claude Code transcript JSONL (fixture: `tests/fixtures/transcript.jsonl`).
- `skills/harness-audit/scripts/audit.sh`: read-only heuristic audit; a test asserts it creates no files.
- `docs/examples/guard_adapter.py`: stdlib adapter that runs the template's guard outside Claude Code; fails closed.
- `evals/<case>/`: `prompt.md` (front-matter needs `max_turns`) and at least two graders in `graders/`; a `tool_used`
  grader's `input_match` must name an existing skill folder.

## Cross-file invariants the tests check

- The template test count (currently 117) must appear as "`<n> tests`" in both `README.md` and
  `skills/harness-scaffold/SKILL.md`. Adding or removing a template test means updating both.
- `plugin.json` version = marketplace entry version = top `## [x.y.z]` in `CHANGELOG.md`.
- `docs/HARNESS-ENGINEERING-PRACTICES.md` must keep the heading `## 14. Production-grade checklist`, and every figure added
  to it needs a source tag.

## Conventions

- New guard rule: write a must-block test (watch it fail) and a must-allow test in the template tests first, then change the guard.
- The repo uses SHA-256 git object IDs; CI checks out with plain `git` because `actions/checkout` cannot fetch them.
