# Using the guard outside Claude Code

The plugin and the template are built for Claude Code. The guard itself is not tied to it: it is a script that
takes one tool call as JSON and returns a decision. Any agent loop that can run a subprocess can use it, for
example a custom Python loop, a LangGraph node or an OpenAI Agents SDK tool wrapper.

## The contract

Run `bash kernel/hooks/guard.sh` from a scaffolded project (or `make minimal` first for just the core).

| | |
|---|---|
| Environment | `HARNESS_DIR` = the project root (holds `kernel/` and `avatars/`; `.harness/active` names the avatar) |
| Input (stdin) | `{"tool_name": "Bash", "tool_input": {"command": "git push --force"}}` |
| Allow | exit 0 and no output |
| Deny or ask | exit 0 and `{"hookSpecificOutput": {"permissionDecision": "deny" or "ask", "permissionDecisionReason": "WHAT: … WHY: … FIX: …"}}` |
| Cannot evaluate | exit 2 with a message on stderr: treat it as deny (fail closed) |

Rules match on `tool_name` (a regex over Claude Code's names: `Bash`, `Read`, `Write`, `Edit`, `mcp__…`) and on
`tool_input.command`, else `tool_input.file_path`, else the whole input JSON. Map your own tools onto those names
and keys, or add rules that match your names in `kernel/guardrails.json`.

## Python

`docs/examples/guard_adapter.py` (stdlib only) wraps the contract and fails closed on every error:

```python
from guard_adapter import check, check_mapped
decision, reason = check_mapped("/path/to/project", "shell", "git push --force origin main")
if decision == "deny":
    observation = reason          # don't run it; hand WHAT / WHY / FIX back to the model
elif decision == "ask":
    observation = ask_human(reason)
else:
    observation = run_shell(cmd)
```

Call it before every tool your loop runs, not only shell commands: file writes and connector calls carry the
secret, money and tamper rules.

## What does not carry over

- **The Stop gate** (`verify-gate.sh`) relies on Claude Code's Stop hook. In your own loop, run the active
  feature's check before you accept "done": `bash scripts/verify-feature.sh avatars/<name>/feature_list.json <id>`.
- **Session start and the audit log** are Claude Code hooks too. Their scripts read the same JSON shapes, so you
  can call `kernel/hooks/session-start.sh` when a session begins and pipe each finished call into
  `kernel/hooks/audit-log.sh`.
- **The sandbox** is a Claude Code feature. Elsewhere, run tools in a container or VM; the guard is a floor against
  mistakes, not a security boundary.
