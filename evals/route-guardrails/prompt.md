---
name: route-guardrails
tags: [routing]
max_turns: 6
allowed_tools: [Read, Glob, Grep, Skill]
---

block my agent from reading .env files but keep .env.example readable
