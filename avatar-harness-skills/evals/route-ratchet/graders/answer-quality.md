---
type: llm
---
Pass only if the answer starts from captured evidence of the exact failure, classifies which layer failed (context, constraint, verification or planning), turns it into a check such as a hook rule or test instead of another prose line, and tests it both ways: a case that must now be caught and a similar legitimate case that must still pass. Fail if it only adds a CLAUDE.md sentence.

Nice to have (not required): Says to record the fix in DECISIONS.md. Re-runs the failing task in a fresh session.
