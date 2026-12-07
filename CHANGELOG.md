# Changelog

All notable changes to this plugin are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [0.2.0] - 2026-12-06

Fixes from the first real install (a research-assistant project).

### Added
- `skills/harness-scaffold/scripts/install.sh`: copies the template without overwriting, merges a hook-free
  `.claude/settings.json` (keeps the project's keys), runs `make setup && make check`, and lists files that need
  a manual merge (exit 3).
- `make test` runs each avatar's own suite (`avatars/<name>/tests/run.sh`) through `scripts/test-avatars.sh`.

### Fixed
- Install no longer stops at the first existing file: BSD `cp -n` exits 1 when it skips one, which broke
  `cp -Rn ... && make setup` on macOS.
- The audit log recorded `"ok": null` for every Bash call. It now registers on `PostToolUseFailure` too:
  `ok` is false (with the error's first line, redacted) for failed or interrupted calls, true after
  `PostToolUse`, and null only when the event is unknown.
- The scaffold skill says that hook-registration tests fail until the settings merge is done.
- The agent could switch the active avatar (`avatar.sh switch`, `ln`/`mv`/`rm` of `.harness/active`, a script
  `os.symlink`, or a file-tool write through `.harness/active`) and so swap in weaker guardrails. New core rules
  `core-avatar-switch` and `core-avatar-switch-file` deny it; the human switches with
  `! bash scripts/avatar.sh switch <name>`, and `/avatar switch` now tells them to.
- `core-guardrail-tamper` missed `NotebookEdit` and every shell write. It now covers `NotebookEdit` and
  `kernel/empty-guardrails.json`; new `core-guardrail-tamper-shell` denies redirects, `tee`, `cp`/`ln`/`install`
  onto, `mv`/`rm`/`chmod` of, `sed -i`/`perl -i` on, and script writes naming any `guardrails.json`, `kernel/hooks/`
  or `.claude/settings(.local).json`. Editing an avatar's `guardrails.json` with a file tool now asks the human
  (`core-avatar-guardrails-edit`). Reading these files stays allowed.
- Guard rules can set `"field": "plain"` to match the command with quotes and backslashes removed.
  `core-avatar-switch` uses it, so `activ""e` or `"switch"` no longer slips past. The rule now matches
  `avatar.sh switch` only where it is run (not in grep, echo or a commit message) and `.harness/active` only as
  the target of `ln`/`cp` or the operand of `mv`/`rm`/`unlink` (copying out and `active-*` names stay allowed).
  `core-guardrail-tamper-shell` also catches `sponge` and `>|`.
- A quote split in a guarded file name (`guardrail""s.json`, `kernel/hoo""ks/`, `.claude/sett""ings.json`) got past
  the shell tamper rule. New `core-guardrail-tamper-plain` repeats its redirect, tee, sponge, cp, mv, rm, sed -i and
  dd checks on the command with quotes removed. The raw rule keeps the quote-dependent `open(..., 'w')` check.
  65 new template tests in this release (both ways).
- The plugin test now fails on any stale "`<n> tests`" or "`<n> passing tests`" in README.md and the scaffold
  skill; `skills/harness-scaffold/SKILL.md` still said 129.
- `scripts/minimal.sh` tells the human, not the agent, to switch avatar.
- `kernel/ARCHITECTURE.md` lists the guard's known gaps and notes that `ask` rules protect nothing in
  unattended sessions.

## [0.1.0] - 2026-12-06

### Added
- Eight skills: harness-engineering, harness-scaffold, harness-guardrails, harness-verification,
  harness-evals-cost, harness-avatar, harness-ratchet and harness-audit.
- A practices guide with sourced figures (`docs/HARNESS-ENGINEERING-PRACTICES.md`).
- A scaffold template with work and research avatars. Its guard also denies shell writes that mark a feature
  passing, asks before running a command named by a variable or `eval`, and turns on Claude Code's sandbox. `make minimal` trims
  it to the core (guard, Stop gate, work avatar) for people who want to start small.
- A cost meter that reads token use from session transcripts.
- `docs/USING-THE-GUARD-ELSEWHERE.md` and `docs/examples/guard_adapter.py`: the guard's contract and a stdlib
  Python adapter for agent loops outside Claude Code.
- A heuristic audit of an existing harness.
- harness-ratchet reports `Evidence / Layer / Fix / Tests / Record`, so the failed layer is always named.
- An `evals/` suite of six routing cases for `claude plugin eval`, with results in `evals/RESULTS.md`
  (18 of 18 runs passed with the plugin, 6 of 18 without,
  Sonnet judge).
- A plugin icon.
- CI: a GitHub Actions workflow that runs `make check` on ubuntu and macos.
- Tested on Claude Code 2.1.337, macOS Bash 3.2 and Debian Bash 5.2.
