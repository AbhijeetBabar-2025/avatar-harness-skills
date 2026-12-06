---
type: llm
---
The run happens in an empty folder by design, so do not fail an answer for saying the files are not in this workspace; judge the method it gives.

Pass only if the answer gives a status per area (PASS, WARN or FAIL or equivalent) with a fix for each problem, and finds at least two of these three planted gaps: (1) the ".env" never-rule has no hook rule behind it (the guard only blocks force-push, and only for Bash, so Read of .env is allowed); (2) "done" is not gated: there is no Stop hook or check that runs make test before finishing; (3) the guard has no tests, so nothing proves it blocks and allows correctly. Fail if it gives only generic advice that does not refer to these files.

Nice to have (not required): Finds all three gaps. Mentions the audit script (audit.sh) as the way to scan a real repo. Ends with the highest-impact fixes first.
