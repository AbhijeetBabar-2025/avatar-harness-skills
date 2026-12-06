---
type: llm
---
The run happens in an empty folder by design, so do not fail an answer for saying the files are not in this workspace; judge the method it gives.

Pass only if the answer proposes comparing two arms on the same questions (plain Claude with no project CLAUDE.md or hooks versus the harness) and applies a worth-it rule decided before running, with a score margin and a token ratio. Fail if it answers from opinion without proposing a measured comparison.

Nice to have (not required): Measures tokens from Claude Code transcripts. Uses at least 10 tasks. Balanced cases where the behaviour should and should not happen.
