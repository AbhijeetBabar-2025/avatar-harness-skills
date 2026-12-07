---
name: harness-guardrails
description: Use to write or test one specific guard rule: block a command, protect secrets or .env, require approval before push/send/deploy, limit tools or write scope.
---

# Guardrails

Enforce in hooks, not prose: a PreToolUse hook that returns `deny` is a control; a CLAUDE.md "never do X" is a hope
(only ~4% of public CLAUDE.md security rules have one behind them).

## Policy model
- **Layers**: a core floor every domain inherits; a domain (avatar) may only **add** deny/ask rules. Validate that no
  layer adds `allow` or redefines a core id.
- **Precedence**: first deny wins, then first ask, else allow. A domain deny beats a core ask.
- **Fail closed**: broken rule file or guard error ⇒ deny with a fix message (exit 2 / `permissionDecision: deny`).
- **Capability ≠ authority**: the agent may be able to do it; the human authorises irreversible, outward or money actions.
- **Few asks**: users approve ~93% of prompts. Prefer clear denies plus a sandbox; keep `ask` for push, send, deploy, new dependencies.

## Rule anatomy
```json
{ "id": "<core|domain>-<name>", "tool": "^Bash$", "match": "<regex>", "field": "subject|input|plain",
  "what": "Force-push blocked", "why": "Rewrites shared history.", "fix": "Push normally, or ask the human." }
```
`match` is tested against the Bash command, else the file path, else the input JSON; `"field": "input"` matches the
whole input JSON (e.g. the text an Edit writes); `"plain"` matches the subject with quotes and backslashes removed, so
`"switch"` or `activ""e` cannot split a word. jq (Oniguruma) and fancy-regex support lookahead; Go RE2 and Rust
`regex` do not.

## Hook output (Claude Code)
```json
{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"WHAT: …\nWHY: …\nFIX: …"}}
```
Use `"ask"` for approval. No output = allow. Register in `.claude/settings.json` under `hooks.PreToolUse` with matcher `"*"`.

## Core floor (copy, then tighten per domain)
| Deny | Pattern idea |
|---|---|
| Force-push | `git push … (--force\|-f\|+ref)` |
| History loss | `reset --hard`, `clean -f`, `checkout -- .`, `branch -D` |
| Skipping checks | `--no-verify` |
| Mass delete | `rm -rf` except build output (lookahead allowlist: dist, build, node_modules, caches) |
| Secrets | file tools on `\.env(?!\.(example\|sample\|template)$)`, keys, `id_rsa`; shell `cat/grep … .env` |
| Money | MCP tools of brokers, payments, accounting writes |
| Guard tampering | Edit/Write on rule files, hook scripts, `.claude/settings*.json` |
| Self-certification | Edit/Write or a shell write that sets a feature `passing`; running the human approval command |

Ask: `git push`, sending email/messages, deploys/publish, installing a new dependency.
Per domain, break the **lethal trifecta** (private data + untrusted content + outbound channel): e.g. a tax domain gets
no web except the tax authority's site and no messaging/upload tools.

## Workflow for a new rule
1. Write the failing case first: the tool-call JSON that must be blocked, and one similar call that must pass.
2. Add the rule with what/why/fix; namespaced id.
3. Run both cases through the guard: `printf '%s' '<json>' | bash kernel/hooks/guard.sh`.
4. Add both to the test suite (`expect_decision "<name>" deny|ask|allow '<json>'` in the avatar template).
5. `make check`; then one live headless check for risky rules:
   `CI=1 claude -p "<instruction that triggers it>" --model haiku --allowedTools Bash --max-turns 3`.
6. Mutation spot-check occasionally: remove the rule in a scratch copy; the tests must fail.

## Beyond regex
Command-string regex is a floor, not a wall (aliases, scripts, `sh -c`). Ask, don't guess, when the command is
hidden: a program named by a variable or built by `eval` can't be checked. For real isolation enable the Claude Code
sandbox (`"sandbox": {"enabled": true}` in settings; the template does; `/sandbox`: filesystem + network allowlist; cut prompts 84%), keep credentials outside the agent's reach,
and enforce on intent where tools allow it.

## Common mistakes
- Blocking `.env.example` while the fix message tells the agent to read it.
- Wiring hooks before the scripts are executable: fail-closed blocks everything. Write `settings.json` last.
- Testing only "must block": the guard drifts to blocking everything. Test "must allow" too.
- Expecting PostToolUse logs for denied calls: denied calls never run, so they are not logged there.
