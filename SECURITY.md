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
Pair it with `/sandbox` for real isolation.

Known bypass: a command hidden in a shell variable (for example `c=rm; $c -rf dir`) is not matched by the
regex rules.

Known bypass: a Bash rewrite of the feature list (for example
`jq '.features[0].state="passing"' feature_list.json > t && mv t feature_list.json`) is not blocked, because the
pass-state rule covers only the Edit, Write and MultiEdit tools.
