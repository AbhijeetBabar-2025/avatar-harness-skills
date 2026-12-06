#!/usr/bin/env python3
"""Call the harness guard from any agent loop (not only Claude Code). Python 3 stdlib only.

The guard is kernel/hooks/guard.sh in a scaffolded project. It reads one tool call as JSON on stdin,
{"tool_name": ..., "tool_input": {...}}, and decides allow / ask / deny from kernel/guardrails.json plus the
active avatar's rules. Rules match Claude Code tool names, so map your tools onto them (see TOOL_MAP).

Use as a library:
    from guard_adapter import check
    decision, reason = check("/path/to/project", "Bash", {"command": "git push --force"})
    if decision == "deny": ...   # do not run the tool; give `reason` (WHAT / WHY / FIX) back to the model
    if decision == "ask":  ...   # ask your human before running it
Or from a shell:
    python3 guard_adapter.py /path/to/project Bash '{"command": "git push --force"}'
"""
import json
import os
import subprocess
import sys

# Your loop's tool names -> the guard's tool names and the input key its rules read.
TOOL_MAP = {
    "shell": ("Bash", "command"),
    "run_command": ("Bash", "command"),
    "read_file": ("Read", "file_path"),
    "write_file": ("Write", "file_path"),
    "edit_file": ("Edit", "file_path"),
}


def check(project_dir, tool_name, tool_input, timeout=10):
    """Return (decision, reason). decision is "allow", "ask" or "deny". Fails closed: any error is "deny"."""
    guard = os.path.join(project_dir, "kernel", "hooks", "guard.sh")
    if not os.path.isfile(guard):
        return "deny", ("WHAT: guard not found at %s\nWHY:  without the guard no rule is checked\n"
                        "FIX:  pass the root of a scaffolded project" % guard)
    call = json.dumps({"tool_name": tool_name, "tool_input": tool_input})
    env = dict(os.environ, HARNESS_DIR=os.path.abspath(project_dir))
    try:
        p = subprocess.run(["bash", guard], input=call, capture_output=True, text=True, env=env, timeout=timeout)
    except (OSError, subprocess.TimeoutExpired) as e:
        return "deny", "WHAT: guard did not run (%s)\nWHY:  fail closed\nFIX:  check bash and jq are installed" % e
    if p.returncode == 2:
        return "deny", p.stderr.strip() or p.stdout.strip()
    if p.returncode != 0:
        return "deny", "WHAT: guard exited %d\nWHY:  fail closed\nFIX:  %s" % (p.returncode, p.stderr.strip())
    if not p.stdout.strip():
        return "allow", ""
    try:
        out = json.loads(p.stdout)["hookSpecificOutput"]
        return out["permissionDecision"], out.get("permissionDecisionReason", "")
    except (ValueError, KeyError, TypeError):
        return "deny", "WHAT: unreadable guard output\nWHY:  fail closed\nFIX:  run the guard by hand and read it"


def check_mapped(project_dir, my_tool, value):
    """check() for a tool from TOOL_MAP, e.g. check_mapped(dir, "shell", "rm -rf src")."""
    if my_tool not in TOOL_MAP:
        return "deny", "WHAT: unmapped tool %r\nWHY:  unknown tools are not checked\nFIX:  add it to TOOL_MAP" % my_tool
    name, key = TOOL_MAP[my_tool]
    return check(project_dir, name, {key: value})


if __name__ == "__main__":
    if len(sys.argv) != 4:
        sys.exit("usage: guard_adapter.py <project_dir> <tool_name> '<tool_input JSON>'")
    decision, reason = check(sys.argv[1], sys.argv[2], json.loads(sys.argv[3]))
    print(decision)
    if reason:
        print(reason, file=sys.stderr)
    sys.exit({"allow": 0, "ask": 1}.get(decision, 2))
