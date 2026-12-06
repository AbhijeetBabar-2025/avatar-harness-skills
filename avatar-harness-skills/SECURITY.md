# Security

## Reporting a vulnerability

Report vulnerabilities privately through the security advisories of the repository at https://github.com/AbhijeetBabar-2025/avatar-harness-skills (Security tab, "Report a vulnerability").
Please do not open a public issue for a security problem.

## Scope

In scope:
- Guard bypasses: a command or file read that the guard should block but allows.
- Fail-open paths: any case where the guard or verify gate errors and lets the action through.
- Secret leakage through logs.

## Limits

The guard is a regex floor, not a security boundary. It catches common mistakes, not a determined attacker.
The scaffold template enables Claude Code's sandbox by default for real filesystem and network isolation.

Handled since the first draft:
- A command run through a shell variable or `eval` (for example `c=rm; "$c" -rf dir`) is not checked by text, so the
  rule `core-indirect-command` asks the human instead.
- A Bash rewrite that marks a feature passing (for example
  `jq '.features[0].state="passing"' feature_list.json > t && mv t feature_list.json`) is denied by
  `core-pass-state-shell`.

Still possible: indirection the text cannot show, such as a script written earlier and run later, an alias, or a
program that edits files itself. The sandbox and the human approval of outward actions are the backstop.
