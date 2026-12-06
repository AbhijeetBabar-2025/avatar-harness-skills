---
name: route-ratchet
tags: [routing]
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

The agent made the same mistake twice this week, make sure it never happens again. Both times it edited generated build output instead of the source: the transcript shows `Edit dist/app.js`, and the next `npm run build` wiped the change. My harness checks tool calls with a PreToolUse hook that reads rules from kernel/guardrails.json, and its tests live in tests/run.sh.
