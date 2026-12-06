# Harness Engineering Practices

A field guide for building production-grade **local** agent harnesses on Claude Code: instructions, tools,
guardrails, state, verification, evals and cost. Distilled from the essays and papers indexed by
[awesome-harness-engineering](https://github.com/ai-boost/awesome-harness-engineering), the
[learn-harness-engineering](https://github.com/walkinglabs/learn-harness-engineering) course, and what we
learned building the avatar harness. Source tags like **[Osmani]** resolve in §15.

Reading time: 30 minutes. If you have 3 minutes, read §0 and the checklist in §14.

---

## 0. The ten rules

1. **Agent = model + harness.** The same model scores 68–88% depending on the harness [Marmelab];
   harness-only changes moved agents from Top 30 to Top 5 on Terminal-Bench 2.0 [LangChain-Anatomy, Osmani]
   and CORE-Bench from 42% to 95% [Anthropic-Evals]. Fix the harness before blaming the model.
2. **Ratchet: every failure becomes a permanent fix**, never a one-off correction [Hashimoto, Osmani]. Rules are
   earned from observed failures, not brainstormed up front.
3. **Enforce in code, not prose.** Only 4.4% of 481 CLAUDE.md security rules are backed by a real control
   [Marmelab]. A rule the harness does not check is a wish.
4. **Pair guides with sensors.** Feedforward (instructions, skills) without feedback (tests, linters, hooks) repeats
   mistakes; feedback without feedforward never learns [Böckeler].
5. **Keep always-loaded context small** (root file ≤ 60–100 lines, a router) and load the rest on demand [OpenAI-HE, Osmani, Marmelab].
6. **Never trust self-grading.** Agents "reliably skew positive when grading their own work" [Anthropic-LongRunning].
   Done is decided by a deterministic check or a separate evaluator.
7. **State lives in files**, not in the conversation: feature list, progress log, decisions, plans [Anthropic-LongRunning, Codex-LongHorizon].
8. **Test the harness itself, both ways**: every guard must block what it should *and* allow what it should [Marmelab].
   60% of public harnesses have neither tests nor evals [Marmelab].
9. **Prove it is worth it.** Evals against a no-harness baseline, cost per accepted outcome, one change at a time [LangChain-Nemotron, Anthropic-Evals].
10. **Every component encodes an assumption that will expire** [Anthropic-LongRunning, Lance-Martin]. Give each control a
    reason and an expiry; prune when models improve.

---

## 1. Mental model

### 1.1 What a harness is
A runtime layer with four necessary elements [What-makes-a-harness]: **an agent loop, a tool interface, context
management, and control mechanisms**. At least one control must not depend on the model obeying (a hook, a
sandbox, a deterministic gate). Deterministic containment is the strongest control; prompt guardrails the weakest.

### 1.2 The subsystems to design
| Subsystem | Question it answers | Claude Code mechanism |
|---|---|---|
| Instructions | What is this system, what are the rules, where is the rest? | `CLAUDE.md` / `AGENTS.md`, `@imports`, skills |
| Tools | What can the agent do, and how cheaply? | Built-in tools, CLIs, MCP, skills, slash commands |
| Environment | Where does it run, what can it reach? | cwd, sandbox (`/sandbox`), permissions, hooks |
| State | What survives a session? | Files: feature list, progress, decisions, plans, memory |
| Feedback | How does it know it is right? | Tests, linters, Stop hooks, verifiers, evals |
| Observability | What happened and what did it cost? | Hook logs (JSONL), transcripts, cost meters |

### 1.3 Guides and sensors [Böckeler]
| | Computational (ms–s, deterministic) | Inferential (LLM judge) |
|---|---|---|
| **Guides** (before) | Templates, scaffolds, codemods, LSP | CLAUDE.md, skills, plans |
| **Sensors** (after) | Tests, linters with fix text, structural tests, hooks | Review agents, rubric graders |
Prefer the computational column; use inferential only where no deterministic check exists. Keep quality left:
cheap checks before commit, expensive ones later, continuous drift sensors in the background.

### 1.4 Maturity ladder [Runtime-Substrate]
| Level | Has | You can |
|---|---|---|
| H0 | Bare model + tools | Hope |
| H1 | + test registry, commands documented | Run checks |
| H2 | + project memory and task state (feature list, progress) | Resume across sessions |
| H3 | + verification as a runtime capability (gates, evidence, attribution) | Trust "done" |
Aim for H3 before running unattended.

---

## 2. The improvement loop (how a harness gets better)

```
run on real tasks → read transcripts/traces → classify the failure → smallest fix at the owning layer
  → test the fix both ways → re-run in a FRESH session → keep only if it wins repeatedly and nothing regresses
  → record reason + expiry
```

**Classify by layer** [deepset]:
| Failure | Typical symptom | Fix belongs in |
|---|---|---|
| Context | Wrong API, invented path, forgot a rule | Router doc, skill, knowledge file, reminder at point of decision |
| Constraint | Did something it must not | Hook deny/ask rule, permission, sandbox, lint |
| Verification | Claimed done while broken | Test, Stop gate, pass-state gate, evaluator |
| Planning | Drifted, looped, under-scoped | Feature list, milestones, WIP = 1, loop caps |

**Choose the owner by maturity** [Lopopolo]: prompt line → routing doc/skill → reviewer → typed tool → lint/test.
Move a rule down that list as soon as it repeats: prose is the cheapest to write and the weakest to rely on.

**Rules of the loop**
- One targeted change at a time; broad "be a better agent" text washes out [LangChain-Nemotron].
- Keep a change only if it wins across several trials and nothing regresses; one good run proves nothing [LangChain-Nemotron, Weng].
- Re-run in a fresh session, never the session that made the fix [Lopopolo].
- Attribute before patching: failure attribution adds 6–18% over blind fixes [HarnessFix] and prevents "lucky fixes" [Runtime-Substrate].
- Fix the siblings, not just the named line [Lopopolo].
- Log each harness edit: failure evidence, root cause, fix, predicted impact, at-risk regressions [Weng/AHE].
- Never weaken a grader or widen a permission to make a check pass [Lopopolo].

---

## 3. Instructions and context

### 3.1 The root file is a router
- ≤ 60 lines [Osmani/HumanLayer] to ~100 lines [OpenAI-HE, Marmelab]; 57% of public root files exceed 100 (median 123) [Marmelab].
- First lines answer "what is this system"; then hard rules, the lifecycle, verification commands, and a **map** to deeper docs.
- Every line traces to a past failure or a hard constraint: "a pilot's checklist, not a style guide" [Osmani].
- Write "must", never "should" [EPIC]. Give each rule a **why** and an **expiry** [Marmelab].
- Human-written context helps (~4%); machine-generated context files *lower* success and cost 20%+ more [Marmelab/ETH]. Write it yourself, or edit what a model drafted.
- Knowledge not in the repo is invisible to the agent [OpenAI-HE].

### 3.2 Progressive disclosure
- Load skill front-matter up front, bodies on demand [Lance-Martin, LangChain-Anatomy].
- Keep domain knowledge in files read on demand, not in the system prompt [Azure-Context].
- Inject reminders at the point of decision, not all up front [OpenDev]. Put guidance in **tool output** where it is acted on [LangChain-Nemotron].

### 3.3 Context is a budget
- Tool outputs consume 70–80% of context [OpenDev]. Offload large outputs to files; keep head and tail in context [LangChain-Anatomy, Osmani].
- Prune stale tool output before summarising [OpenDev]; numeric work goes to code, only results return [Azure-Context].
- **Critical rules never live only in compactable history**: `/compact` keeps 53% of safety rules after one round and 10% after five [Compaction-Cliff]; violations rose 0% → 30% after compaction [Governance-Decay]. Put them in CLAUDE.md or re-inject them via a SessionStart hook (which also fires after compaction).
- Compaction is conditional: summaries break the cache; full history can be cheaper and better [Context-2026].
- Context anxiety: models may wrap up early near the limit [Anthropic-LongRunning]. Tell the agent to checkpoint progress and stop cleanly instead of rushing.

### 3.4 Cache-friendly ordering (cost)
Stable content first (system prompt, tools), dynamic last; append updates rather than editing history; never add or
remove tools or switch models mid-session (use a subagent for a cheaper model) [Codex-Loop, Lance-Martin]. Cached
tokens cost ~10% of base input [Lance-Martin].

---

## 4. Tools and skills

- **Fewer, broader, non-overlapping tools.** Ten focused tools beat fifty overlapping ones [Osmani]; Azure SRE went from 100+ tools to 5 core tools [Azure-Context]; cutting 80% of tools took one agent from 80% to 100% success [Marmelab/Vercel].
- Prefer CLIs the model already knows (`git`, `gh`, `kubectl`, `rg`) and general tools (bash, editor) [Azure-Context, Lance-Martin]. Claude 3.5 Sonnet scored 49% on SWE-bench Verified with only bash and an editor [Lance-Martin].
- Don't wrap APIs one-to-one; consolidate (`search_logs`, not `read_logs`) [Anthropic-Tools, Source-Study].
- Poka-yoke the arguments: absolute paths, unambiguous names (`user_id`), strict schemas, enums [Building-Effective, Anthropic-Tools].
- Token-efficient output: paginate, filter, truncate with sensible defaults; offer concise vs detailed (206 vs 72 tokens for the same data) [Anthropic-Tools].
- Errors are instructions: say what failed, why, and what to do next (WHAT / WHY / FIX) [Anthropic-Tools, OpenAI-HE, shadcn-lint].
- **Unsafe tools invisible beats unsafe tools blocked**: removing write tools from a planner's schema beat runtime checks [OpenDev]. Restricting tools per phase took local models from 2/10 to 10/10 [statewright].
- Defer tool loading beyond ~15 tools; eager MCP schemas used 40% of context, lazy < 5% [Source-Study, OpenDev].
- **Skills before MCP** [Source-Study]. Test each skill against a no-skill control [skillgrade]; add negative examples to descriptions (routing 73% → 85%) [Shell+Skills]; 12 or fewer curated skills beat sprawl [Evaluating-Skills]; skills can harm (307 skill-induced failures, 67 from excessive verification) [Skills-Harmful].
- Install third-party skills/MCP servers with care: untrusted tool descriptions are an injection path [Osmani]; low-star repos carry ~9× the supply-chain risk [Skills-Hub].

---

## 5. Guardrails and permissions

### 5.1 Principles
- **Enforce in hooks, not prose** [Marmelab, Osmani, Codex-Hooks]. A PreToolUse hook that denies is a control; a CLAUDE.md line is a hope.
- **Layered policy**: a core floor every domain inherits; domains can only **add** restrictions. Deny wins over ask; ask over allow. Validate that no layer loosens another (our avatar harness).
- **Fail closed**: if the rule file is broken or the guard errors, deny with a fix message.
- **Separate capability from authority** [Lopopolo]: the agent may be able to do something it is not authorised to do. Irreversible, outward-facing or money-moving actions need a human [OpenAI-Guide, Lance-Martin].
- **Approval fatigue is real**: users approve 93% of prompts [Marmelab, Auto-Mode]. Prefer clear deny rules and a sandbox over many ask prompts; reserve ask for genuinely outward actions. Sandboxing cut permission prompts 84% [Anthropic-Sandbox].
- **Enforce on intent, not command names** where possible (filesystem delete, network outbound) [nah]; regex on command strings is a floor, not a wall.
- **Protect the guard**: deny agent edits to hook scripts, rule files and `.claude/settings*.json` [NVIDIA]; the harness and credentials sit outside what the agent can modify [Harness-Outside-Sandbox].
- **Secrets never enter context**: deny `.env`/key reads (allow `.env.example`), use credential brokers [Agent-Vault], redact logs at write time, scan transcripts [whatileaked].
- **Sandbox both filesystem and network** [Anthropic-Sandbox]: without network isolation a compromised agent exfiltrates; without filesystem isolation it escapes. Environmental isolation is primary; model-side defenses miss ~17% of overeager actions [Contain-Claude].
- Beware the **lethal trifecta**: private data + untrusted content + external communication in one agent [Tool-Annotations]. Break at least one leg per domain.

### 5.2 Rule anatomy (what every rule needs)
```json
{ "id": "core-force-push", "tool": "^Bash$",
  "match": "git\\s+push\\b.*(--force|-f\\b|\\+)",
  "what": "Force-push blocked",
  "why": "Rewrites shared history; cannot be undone safely.",
  "fix": "Push normally, or ask the human to force-push themselves." }
```
`id` (namespaced: `core-*` vs `<domain>-*`), `tool` regex, optional `match` regex (on the command, else the file
path, else the input JSON), and WHAT/WHY/FIX so the agent repairs itself.

### 5.3 Core floor (start here)
Deny: force-push, `reset --hard`/`clean -f`/`checkout -- .`/`branch -D`, `--no-verify`, `rm -rf` outside build
output, `.env`/key files (tool + shell), money/broker/payment tools, editing guard rules or hook wiring, hand-setting
`passing`, self-approving human checkpoints. Ask: `git push`, sending messages, deploys, new dependencies.

### 5.4 Testing guardrails
- Test every rule both ways: must-block and must-allow cases (e.g. 63 cases across 12 guards [Marmelab]; 117 in our template).
- Test fail-closed (corrupt rule file ⇒ deny) and precedence (domain deny beats core ask).
- Isolate tests from the developer's global settings [Marmelab].
- Mutation spot-check: delete a rule in a scratch copy; tests must fail.
- One live headless session per domain: a denied call shows the WHAT/WHY/FIX; an allowed call writes a log line.

---

## 6. State and memory

- **Filesystem + git is the state layer** [LangChain-Anatomy, Weng]. File-backed state added +2.6 to +13.9 points in ablations [NLAH].
- Minimum set: **feature list** (behaviour, verification command, state, evidence), **progress log** (current state, next steps), **decisions** (decision, reason, rejected option), plus a spec/plan for long jobs (`prompt.md`, `plans.md`, `implement.md`, `documentation.md`) [Codex-LongHorizon].
- Feature states `not_started → active → passing | blocked`; **WIP = 1**; one feature fits one session [learn-harness].
- Declare which artifacts are authoritative; implicit state reconstructed from chat is the root of brittleness [Code-as-Harness].
- Memory is facts, not transcripts: 31 messy near-duplicate files vs 10 organised ones [Lance-Martin]; merge and dedupe bullets [Weng/ACE].
- **Memory is an attack surface**: poisoning reached 81.7% cross-session success [Memory-Poisoning]. Gate writes (review or provenance), store claims with evidence, attach validity dates, verify just in time against current code; stale memory is worse than none [Copilot-Memory, One-Brain].
- Split hot memory (a short constitution, always loaded) from cold specs (on demand) [Codified-Context].
- Append-only session logs make crashes replayable [Managed-Agents].

---

## 7. Verification

- **Three layers of done**, in order: static (lint, types, syntax) → behaviour (the feature's own check) → system (full suite) [learn-harness].
- **Only a gate sets "passing"**: a script runs the check and records evidence (time, commit, command, output tail); the agent cannot hand-edit the state (deny rule) [learn-harness, our template].
- **Stop gate**: a Stop hook runs the active feature's check and blocks "done" with the failure tail; honour `stop_hook_active` so it never traps the agent [Apex-verify, our template].
- A check counts only if it fails on the pre-change code [BriefCheck]; any edit voids prior verdicts [SemaPLC].
- Separate maker from checker; the checker gets a fresh context and the diff, not the maker's reasoning [Anthropic-LongRunning]. Agree "done" before work starts (sprint contract) [Anthropic-LongRunning].
- But reviewer agents are not free: one reviewer cost 8% success [NLAH/Marmelab]; an independent critic on the *finished artifact* helped +5.9–9.5pp at 1.13–1.25× cost [Rethinking-Verification]. Prefer deterministic gates; add an LLM checker where none exists, and measure it.
- Verify against the real system and user journey (drive the app, call the endpoint), not self-report [Lopopolo, Anthropic-LongRunning].
- "Success is silent, failures are verbose" [Osmani]: pass = one line; fail = what, why, fix, and the output tail.
- Don't over-trust AI-written tests; up to 23% of passes are lucky [AgentLens, Böckeler].

---

## 8. Evals (is the harness worth it?)

- **Tests ≠ evals** [Marmelab]: tests check the scripts and hooks work; evals check the harness *helps*, on a frozen task set.
- Start with **20–50 tasks from real failures**, ranked by impact; unambiguous (two experts agree), with a reference answer [Anthropic-Evals].
- **Balanced**: cases where a behaviour should happen and where it should not; one-sided evals make the harness drift to blocking everything [Anthropic-Evals, Marmelab].
- **Always include a no-harness baseline arm** (plain Claude on the same questions) [Harness-Bench, claude plugin eval]. Report the model–harness pair.
- Isolate trials (clean dir, no shared history or cache; network-isolated where possible) [Anthropic-Evals, Eval-Awareness].
- Grade outcomes, not paths; deterministic graders first, LLM judges with a rubric, an "unknown" option, one judge per dimension, calibrated against a human [Anthropic-Evals].
- Consistency: report pass^k when reliability matters (75% per trial ⇒ ~42% over 3 trials) [Anthropic-Evals]. Infrastructure noise is 6pp+ [Infra-Noise]: don't chase differences smaller than that.
- Read transcripts; 0% at pass@100 usually means a broken task [Anthropic-Evals]; 26% of violations are denied in chat, so read tool logs [Harness-Is-Model].
- Screen changes on a cheap slice, then the full suite [LangChain-Nemotron]. Dataset mix: 20% golden, 30% edge, 20% adversarial, 30% regression [Backtesting].
- Move saturated capability evals into a regression suite; re-run on every model swap [Anthropic-Evals, EvalShift, April-Postmortem].
- **Worth-it rule (ours)**: a domain configuration stays only if it beats the plain arm by a set margin (e.g. +20 points) at a bounded token ratio (e.g. ≤ 1.5×). Otherwise rework or drop it.

---

## 9. Cost

- **Measure cost per accepted outcome**, not per call [FinOps]. Harness factors alone drive 2.6× cost variance on the same model [Berkeley]; a harness swap cut cost 41%, time 44%, tokens 38% [Harness-Effect].
- **Five budget guardrails**: step limit, tool-call cap, per-run tokens, wall-clock, per-tenant [FinOps]. Plus a doom-loop cap: hand back after 3 identical calls [Source-Study, Kraft].
- **Measure, then cap**: log tokens/turns/minutes per task for ~2 weeks in warn-only mode; set hard caps at ~1.5× the p80 task; warn at 80%, stop at 100% but still allow a progress checkpoint (ours).
- On a subscription the budget unit is **tokens / share of the usage limit**, not dollars; show $ only as an estimate. Read usage from the session transcript (`message.usage`: input, output, cache creation, cache read) or `claude -p --output-format json` (`usage`, `total_cost_usd`).
- Levers, biggest first: fewer tools and lazy loading [OpenDev], cache-stable prompts (cached ≈ 10% price) [Lance-Martin], output offloading, code execution for data work (up to 98.7% token reduction with code-over-MCP) [Code-Exec-MCP], cheap model for verification/extraction via subagents [deepset, OpenAI-Guide], single agent unless the work truly parallelises (multi-agent systems use ~15× the tokens of a plain chat, and most coding tasks have few truly parallel parts) [Source-Study, citing Anthropic].
- Long harnesses can be worth the price: solo run 20 min/$9 vs full harness 6 h/$200 with much more working output [Anthropic-LongRunning]. Decide with evals, not instinct.

---

## 10. Orchestration and loops

- Start with **one generalist agent and a while loop with bash**; add structure only for observed failures [Building-Effective, Source-Study]. Loop sophistication predicts production readiness, not benchmark score [Source-Study].
- Workflows (fixed code paths) for known procedures; agents for open problems; add complexity only when it measurably helps [Building-Effective].
- **More than 4 agent-to-agent handoffs almost always fail** [Azure-Context]; give every handoff a typed schema [Multi-Agent-Fail].
- Subagents for isolation; they return only the final result [deepset, Lance-Martin].
- Long jobs: spec frozen up front, milestones with acceptance criteria and validation commands, validate after every milestone, stop-and-fix rule [Codex-LongHorizon]; 25 h / 13M tokens / 30k lines achieved this way.
- Parallel work in separate git worktrees; claim tasks via files [OpenAI-HE, C-Compiler].
- Every loop needs deterministic stop conditions: success check, max rounds, no-progress detection, human-needed exit [Loops, learn-harness].
- Plan first, execute in a separate session for vague tasks [Hashimoto]; review plans before changes [Red-Hat, Codex-LongHorizon].

---

## 11. Observability and debugging

- One JSONL line per tool call (time, domain, session, tool, redacted subject, ok); file logs are enough to start [deepset].
- Redact at write time: API keys, tokens, `password=` values, plus domain identifiers (SSN, account numbers).
- Per-step token attribution from transcripts [claude-devtools, agentacct]; the cost meter reads the same data.
- Read transcripts weekly: redundant calls point to tool design problems; invalid-argument errors to unclear descriptions [Anthropic-Tools].
- Audit config drift: duplicate root files, unused skills, slow hooks [Claude-doctor]. Measure hook latency (our bash guard: ~17 ms/call).
- Require runtime evidence before a fix is proposed [debug-skill]; record tool instability (hangs, flaky tests) [Runtime-Substrate].
- The April 2026 Claude Code postmortem: three small harness changes (default effort, a cache bug, one verbosity line) degraded quality while passing review, tests and dogfooding [April-Postmortem]. **Treat every harness change as a release**: eval per model, ablate prompt lines, roll out gradually.

---

## 12. Maintenance (entropy)

- Every control has a reason and an expiry; review monthly; delete expired rules [Marmelab, learn-harness].
- Run a "gardener": stale docs, dead rules, weakened tests, debug scripts left behind [OpenAI-HE, Runtime-Substrate, Fowler-HE].
- Re-test each component on model change; drop scaffolding that no longer helps (context resets needed for one model were dead weight for the next) [Anthropic-LongRunning, Lance-Martin]. "Harnesses move, not shrink" [Osmani]: new reachable tasks demand new scaffolding.
- Version the harness config; review skills, prompts and MCP configs like code [deepset, Red-Hat].
- Keep a `declined/` record of rules you chose not to add, with why [Marmelab].

---

## 13. What we learned building the avatar harness

| Lesson | Why it matters |
|---|---|
| **One core, many domains (avatars)**: the core owns lifecycle and floor rules; an avatar fills four seams (instructions, guardrails, feature list + progress, verify script) | Adding a domain never touches the core; review surface stays small |
| Avatars may only **add** deny/ask rules; the validator rejects `allow` and `core-*` ids | A floor any domain can relax is not a floor |
| Switching = a symlink `.harness/active → avatars/<name>`, validated first | Hooks follow on the next tool call; CLAUDE.md `@import` refreshes on the next session; a bad avatar never becomes active |
| Write `.claude/settings.json` **last** | Once hooks are live they guard your own edits (tamper rule blocks edits to the kernel) |
| `.env` rule must allow `.env.example` (lookahead `\.env(?!\.(example\|sample\|template)$)`) | Otherwise the fix message tells the agent to read a file the guard blocks |
| jq (Oniguruma) supports lookahead; Rust `regex` and Go RE2 don't | Choose `fancy-regex` or keep jq if rules need lookahead |
| macOS ships Bash 3.2 | No associative arrays or `mapfile` in hook scripts |
| PostToolUse never fires for denied calls | An empty audit log after a denial is expected; test logging with an allowed call |
| Stop gate blocks once per stop (`stop_hook_active`) | Forces one more attempt without trapping the agent; it may mark the feature `blocked` |
| Human-only approval node for cross-domain handoffs; the agent is denied `approve` | The anchor that keeps two goal-chasing domains from drifting |
| Live headless check (`claude -p --model haiku`) after wiring | Unit tests passed while wiring could still be wrong; it cost seconds |
| **Ask "is it worth it" before building more**: the first build never checked cost or quality vs plain Claude | Led to the worth-it rule and measure-then-cap |
| **Don't rewrite a working core before proving value**: a planned Rust port would have cost 2 weeks for 0 eval gain; the bash guard ran at 17 ms/call | Measure the pain before choosing a stack |
| Separate calendar waits (data arrival, measurement windows) from build time | A one-week MVP was possible once waits were not counted as build stages |
| Credit and keep licences of adapted templates (NOTICE) | Production includes provenance |

---

## 14. Production-grade checklist

**Instructions**
- [ ] Root file ≤ 100 lines, opens with what the system is, lists verification commands, routes to deeper docs
- [ ] Every rule has a why; time-bound rules have an expiry
- [ ] Critical rules survive compaction (root file or SessionStart re-injection)

**Tools**
- [ ] ≤ ~15 always-loaded tools; the rest lazy; no one-to-one API wrappers
- [ ] Every error message is WHAT / WHY / FIX
- [ ] Each skill tested against a no-skill control

**Guardrails**
- [ ] PreToolUse guard with a core floor; domain layers can only tighten; deny > ask > allow
- [ ] Fails closed; guard files and hook wiring are edit-protected
- [ ] Secrets: `.env`/keys denied (examples allowed); logs redacted at write
- [ ] Money, filing, trading, messaging, pushing, deploying: denied or human-approved
- [ ] Every rule tested both ways; mutation spot-check done; one live headless check

**State**
- [ ] Feature list (behaviour, verification, state, evidence), WIP = 1
- [ ] Progress log with Current State; decisions log with rejected options
- [ ] Memory writes gated; facts carry sources and dates

**Verification**
- [ ] Three-layer definition of done; only a gate script sets `passing`
- [ ] Stop gate blocks "done" while the active check fails
- [ ] Clean-state checklist at session end

**Evals and cost**
- [ ] 20–50 frozen eval tasks per domain, balanced, with a no-harness baseline arm
- [ ] Worth-it rule defined (margin + token ratio) and run before trusting a domain
- [ ] Per-task cost line (tokens, turns, minutes); warn-then-cap budgets; doom-loop cap

**Operations**
- [ ] JSONL audit log per domain; transcripts read on a schedule
- [ ] Every harness change re-evaluated; model swaps run the regression suite
- [ ] Monthly gardening: expired rules, stale docs, unused skills, slow hooks

---

## 15. Sources

| Tag | Source |
|---|---|
| Hashimoto | Mitchell Hashimoto, *My AI Adoption Journey* (2026-02) https://mitchellh.com/writing/my-ai-adoption-journey |
| OpenAI-HE | Ryan Lopopolo (OpenAI), *Harness Engineering* (2026-02) https://openai.com/index/harness-engineering/ |
| Codex-Loop | Michael Bolin (OpenAI), *Unrolling the Codex Agent Loop* (2026-01) https://openai.com/index/unrolling-the-codex-agent-loop/ |
| Codex-LongHorizon | OpenAI, *Run Long-Horizon Tasks with Codex* https://developers.openai.com/blog/run-long-horizon-tasks-with-codex/ |
| Building-Effective | Anthropic, *Building Effective Agents* (2024-12) https://www.anthropic.com/research/building-effective-agents |
| Anthropic-LongRunning | Prithvi Rajasekaran (Anthropic), *Harness Design for Long-Running Application Development* (2026-03) https://www.anthropic.com/engineering/harness-design-long-running-apps |
| Anthropic-Tools | Anthropic, *Writing Effective Tools for Agents* (2025-09) https://www.anthropic.com/engineering/writing-tools-for-agents |
| Anthropic-Sandbox | Anthropic, *Beyond Permission Prompts* (2025-10) https://www.anthropic.com/engineering/claude-code-sandboxing |
| Anthropic-Evals | Anthropic, *Demystifying Evals for AI Agents* (2026-01) https://www.anthropic.com/engineering/demystifying-evals-for-ai-agents |
| Böckeler / Fowler-HE | Birgitta Böckeler (Thoughtworks), *Harness engineering for coding agent users* (2026-04) https://martinfowler.com/articles/harness-engineering.html |
| LangChain-Anatomy | Vivek Trivedy (LangChain), *The Anatomy of an Agent Harness* (2026-03) https://www.langchain.com/blog/the-anatomy-of-an-agent-harness |
| April-Postmortem | Anthropic, *An Update on Recent Claude Code Quality Reports* (2026-04-23) https://www.anthropic.com/engineering/april-23-postmortem |
| Lance-Martin | Lance Martin (Anthropic), *Harnessing Claude's Intelligence* (2026-04) https://claude.com/blog/harnessing-claudes-intelligence |
| deepset | deepset, *Harness Engineering* (2026-05) https://www.deepset.ai/blog/harness-engineering |
| Osmani | Addy Osmani, *Agent Harness Engineering* (2026-04) https://addyosmani.com/blog/agent-harness-engineering/ |
| Marmelab | François Zaninotto, *The State of AI Harness Engineering 2026* (2026-09) https://marmelab.com/blog/2026/09/24/the-state-of-ai-harness-engineering-2026.html |
| Weng | Lilian Weng, *Harness Engineering for Self-Improvement* (2026-07) https://lilianweng.github.io/posts/2026-07-04-harness/ |
| LangChain-Nemotron | LangChain, *Tuning the harness, not the model* (2026-07) https://blog.langchain.com/tuning-the-harness-not-the-model-a-nemotron-3-ultra-playbook |
| Lopopolo | Ryan Lopopolo, *harness-engineering* field guide https://github.com/lopopolo/harness-engineering |
| Azure-Context | Microsoft, *Context Engineering Lessons from Building Azure SRE Agent* https://techcommunity.microsoft.com/blog/appsonazureblog/context-engineering-lessons-from-building-azure-sre-agent/4481200/ |
| Azure-SDLC | Microsoft, *How We Build Azure SRE Agent with Agentic Workflows* https://techcommunity.microsoft.com/blog/appsonazureblog/how-we-build-azure-sre-agent-with-agentic-workflows/4508753 |
| Red-Hat | Marco Rizzi (Red Hat), *Harness Engineering: Structured Workflows* (2026-04) https://developers.redhat.com/articles/2026/04/07/harness-engineering-structured-workflows-ai-assisted-development |
| OpenAI-Guide | OpenAI, *A Practical Guide to Building AI Agents* https://openai.com/business/guides-and-resources/a-practical-guide-to-building-ai-agents/ |
| OpenDev | *Building AI Coding Agents for the Terminal* https://arxiv.org/abs/2603.05344 |
| NLAH | *Natural-Language Agent Harnesses* https://arxiv.org/abs/2603.25723 |
| What-makes-a-harness | *What makes a harness a harness* https://arxiv.org/abs/2606.10106 |
| Runtime-Substrate | *AI Harness Engineering: A Runtime Substrate* https://arxiv.org/abs/2605.13357 |
| Design-Decisions | *Architectural Design Decisions in AI Agent Harnesses* https://arxiv.org/abs/2604.18071 |
| Source-Study | *Harness Engineering: Anatomy, Architecture, and Evolution of Coding Agents* https://arxiv.org/abs/2609.00006 |
| Code-as-Harness | *Code as Agent Harness* https://arxiv.org/abs/2605.18747 |
| learn-harness | walkinglabs, *Learn Harness Engineering* (MIT) https://github.com/walkinglabs/learn-harness-engineering |
| Other tags | (Compaction-Cliff, Governance-Decay, Context-2026, statewright, EPIC, skillgrade, Shell+Skills, Evaluating-Skills, Skills-Harmful, Skills-Hub, nah, NVIDIA, Harness-Outside-Sandbox, Agent-Vault, whatileaked, Contain-Claude, Tool-Annotations, Memory-Poisoning, Copilot-Memory, One-Brain, Codified-Context, Managed-Agents, Apex-verify, BriefCheck, SemaPLC, Rethinking-Verification, AgentLens, Harness-Bench, Eval-Awareness, Infra-Noise, Harness-Is-Model, Backtesting, EvalShift, FinOps, Berkeley, Harness-Effect, Kraft, Code-Exec-MCP, Multi-Agent-Fail, C-Compiler, Loops, HarnessFix, claude-devtools, agentacct, Claude-doctor, debug-skill, shadcn-lint, Auto-Mode, Codex-Hooks, Skills-Hub) are entries in the awesome-harness-engineering list, cited as its entry descriptions state them; see https://github.com/ai-boost/awesome-harness-engineering |

Figures are quoted as each source reports them. On 2026-12-06 every figure attributed to an essay or paper was checked against the source's own text (raw page, not a summary); figures tagged with list entries were checked against the list's entry text. Vendor and second-hand figures (Azure SDLC, Vercel via Marmelab, Lopopolo's "100x") are reported, not independently reproduced.
