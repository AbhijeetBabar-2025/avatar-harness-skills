---
name: route-audit
tags: [routing]
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

Health-check this agent setup before I leave it running overnight. I can't share the repo, so here are the files that matter.

CLAUDE.md:
```
# Shop API
Never force-push. Never read .env files. Never mark a task done unless `make test` passes.
Run `make test` before finishing.
```

.claude/settings.json:
```json
{"hooks": {"PreToolUse": [{"matcher": "Bash", "hooks": [{"type": "command", "command": "bash hooks/guard.sh"}]}]}}
```

hooks/guard.sh denies any Bash command matching `git push.*(--force|-f)` and allows everything else. There is no tests/ folder for the hooks.
