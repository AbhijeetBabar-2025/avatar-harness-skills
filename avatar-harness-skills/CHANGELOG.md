# Changelog

All notable changes to this plugin are recorded here. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[Semantic Versioning](https://semver.org/).

## [0.1.0] - 2026-12-06

### Added
- Eight skills: harness-engineering, harness-scaffold, harness-guardrails, harness-verification,
  harness-evals-cost, harness-avatar, harness-ratchet and harness-audit.
- A practices guide with sourced figures (`docs/HARNESS-ENGINEERING-PRACTICES.md`).
- A scaffold template with work and research avatars.
- A cost meter that reads token use from session transcripts.
- A heuristic audit of an existing harness.
- An `evals/` suite of six routing cases for `claude plugin eval` (authored, not yet run).
- A plugin icon.
- CI: a GitHub Actions workflow that runs `make check` on ubuntu and macos.
- Tested on Claude Code 2.1.337, macOS Bash 3.2 and Debian Bash 5.2.
