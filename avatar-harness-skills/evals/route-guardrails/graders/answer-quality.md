---
type: llm
---
The run happens in an empty folder by design, so do not fail an answer for saying the files are not in this workspace; judge the method it gives.

Pass only if the answer enforces the block in a PreToolUse hook rule that returns deny, not in CLAUDE.md prose alone, and includes a must-allow case showing .env.example stays readable. Fail if it only suggests a prose instruction.

Nice to have (not required): The deny message is written as WHAT, WHY and FIX. The block case is written as a failing case first.
