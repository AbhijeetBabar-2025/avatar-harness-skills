---
type: llm
---
Pass only if the answer runs or describes the harness audit script (audit.sh) and reports PASS, WARN or FAIL per area with a FIX for each, also checks by reading that each never-rule in the root file has a hook rule behind it, and checks at least one of: that guard tests exist both ways (must-block and must-allow), or that done is gated. Fail if it gives only generic advice.

Nice to have (not required): Checks both of those reading items. Ends with the three highest-impact fixes. States that the audit does not change the project.
