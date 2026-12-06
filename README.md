# inhouse-skills

A local Claude Code plugin marketplace for in-house skills.

```bash
/plugin marketplace add AbhijeetBabar-2025/avatar-harness-skills
/plugin install <plugin>@inhouse-skills
# or from a local checkout:
# /plugin marketplace add <path-to-checkout>
```

| Plugin | What it does |
|---|---|
| [avatar-harness-skills](avatar-harness-skills/) | Design, build, guard, verify and cost-check local agent harnesses with switchable domain avatars |

Adding a plugin: create `<name>/.claude-plugin/plugin.json` and `<name>/skills/<skill>/SKILL.md`, add an entry to
`.claude-plugin/marketplace.json`, then run `claude plugin validate .` and the plugin's own `make check`.
