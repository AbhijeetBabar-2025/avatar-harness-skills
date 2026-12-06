---
type: llm
---
The run happens in an empty folder by design, so do not fail an answer for saying the files are not in this workspace; judge the method it gives.

Pass only if the answer uses the given evidence (the Edit of dist/app.js wiped by the build), classifies which layer failed (for example a missing constraint, or context about generated files), turns it into an enforced check such as a deny rule on edits under dist/ in kernel/guardrails.json rather than only a prose line, and tests it both ways: an edit under dist/ must be blocked and a similar edit under src/ must still be allowed. Fail if it only adds a CLAUDE.md sentence.

Nice to have (not required): Gives the deny message a fix that points to src/. Says to record the fix in DECISIONS.md. Re-runs the original task in a fresh session.
