# Changelog

All notable changes to this plugin are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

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
