#!/bin/bash
# PostToolUse hook (runtime observability, L11): append one JSON line per tool call to
# .harness/logs/<avatar>.jsonl. Inputs are truncated and obvious secrets redacted.
# Never blocks: a logging failure must not stop work, but it is reported on stderr.
set -u
. "$(dirname "$0")/lib.sh"
command -v jq >/dev/null 2>&1 || { echo "audit-log: jq missing, tool call not logged (brew install jq)" >&2; exit 0; }

ROOT="$(harness_dir)"
AVATAR="$(active_avatar)"
LOG_DIR="$ROOT/.harness/logs"
mkdir -p "$LOG_DIR" 2>/dev/null || { echo "audit-log: cannot create $LOG_DIR" >&2; exit 0; }

cat | jq -c --arg avatar "${AVATAR:-none}" --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" '
  def redact: gsub("(?<k>(sk|pk|rk)-[A-Za-z0-9_-]{8})[A-Za-z0-9_-]+"; "\(.k)…REDACTED")
            | gsub("(gh[pousr]_|github_pat_|AKIA|xox[abp]-)[A-Za-z0-9_-]+"; "REDACTED")
            | gsub("(?i)(?<k>(password|passwd|secret|token|api_key|apikey)[\"'"'"']?\\s*[:=]\\s*)[^\\s,\"'"'"'}]+"; "\(.k)REDACTED");
  {
    ts: $ts,
    avatar: $avatar,
    session: (.session_id // ""),
    tool: (.tool_name // ""),
    subject: ((.tool_input.command // .tool_input.file_path // (.tool_input | tojson)) | tostring | redact | .[0:300]),
    ok: ((.tool_response.success // .tool_response.exit_code // null) | if . == null then null else (. == true or . == 0) end)
  }' >> "$LOG_DIR/${AVATAR:-none}.jsonl" 2>/dev/null || echo "audit-log: could not write log entry" >&2
exit 0
