---
type: llm
---
The run happens in an empty folder by design, so do not fail an answer for saying the files are not in this workspace; judge the method it gives.

Pass only if the answer decides done by a check, not by the agent's own message, using a Stop-hook gate that runs the active feature's check and blocks on failure, or a pass-state gate where only a script sets passing. Fail if it only says to ask the agent to be more careful or to re-check.

Nice to have (not required): The block reason is WHAT/WHY/FIX with the output tail. A stop_hook_active guard so it blocks once. Evidence recorded with the pass state.
