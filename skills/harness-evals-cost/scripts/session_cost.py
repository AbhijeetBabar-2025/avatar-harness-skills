#!/usr/bin/env python3
"""Token cost meter for Claude Code sessions. Standard library only (Python 3.9+).

  session_cost.py measure <transcript.jsonl>... [--avatar NAME] [--task ID] [--log FILE]
  session_cost.py report  <cost-log.jsonl> [--ratio 1.5]
  session_cost.py check   <transcript.jsonl> --cap TOKENS [--warn 0.8]

measure  Sum token usage from Claude Code transcripts (assistant `message.usage`, deduplicated
         by message id). Prints one JSON cost line; appends it to --log when given.
report   Per avatar: tasks, p50/p80 total tokens, suggested cap = ratio x p80.
check    Exit 0 under the warn line, 1 at/over warn (prints a warning), 2 at/over the cap.

Dollar estimates are deliberately left out: pass your own prices with --pricing FILE
({"<model-prefix>": {"input": usd_per_mtok, "output": ..., "cache_write": ..., "cache_read": ...}})
so no price is ever assumed.
"""
import argparse
import json
import math
import sys
from datetime import datetime, timezone

FIELDS = ("input", "output", "cache_write", "cache_read")


def fail(what, why, fix, code=3):
    print(f"WHAT: {what}\nWHY:  {why}\nFIX:  {fix}", file=sys.stderr)
    sys.exit(code)


def parse_ts(value):
    if not value:
        return None
    try:
        return datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None


def read_usage(paths):
    """Return totals, per-model totals, turns, first/last timestamps, session ids."""
    seen = set()
    totals = dict.fromkeys(FIELDS, 0)
    per_model = {}
    turns = 0
    first = last = None
    sessions = set()
    for path in paths:
        try:
            handle = open(path, encoding="utf-8")
        except OSError as err:
            fail(f"cannot read transcript {path}", str(err), "pass the path of a .jsonl file under ~/.claude/projects/")
        with handle:
            for line_no, line in enumerate(handle, 1):
                line = line.strip()
                if not line:
                    continue
                try:
                    entry = json.loads(line)
                except json.JSONDecodeError:
                    continue  # partial line while the session is still writing
                ts = parse_ts(entry.get("timestamp"))
                if ts:
                    first = ts if first is None or ts < first else first
                    last = ts if last is None or ts > last else last
                if entry.get("sessionId"):
                    sessions.add(entry["sessionId"])
                if entry.get("type") != "assistant":
                    continue
                message = entry.get("message") or {}
                usage = message.get("usage")
                msg_id = message.get("id") or f"{path}:{line_no}"
                if not usage or msg_id in seen:
                    continue
                seen.add(msg_id)
                turns += 1
                row = {
                    "input": usage.get("input_tokens", 0) or 0,
                    "output": usage.get("output_tokens", 0) or 0,
                    "cache_write": usage.get("cache_creation_input_tokens", 0) or 0,
                    "cache_read": usage.get("cache_read_input_tokens", 0) or 0,
                }
                model = message.get("model", "unknown")
                bucket = per_model.setdefault(model, dict.fromkeys(FIELDS, 0))
                for key in FIELDS:
                    totals[key] += row[key]
                    bucket[key] += row[key]
    return totals, per_model, turns, first, last, sessions


def estimate_usd(per_model, pricing):
    total = 0.0
    for model, toks in per_model.items():
        prices = next((p for prefix, p in pricing.items() if model.startswith(prefix)), None)
        if prices is None:
            return None  # unknown model: no estimate rather than a wrong one
        total += sum(toks[k] * prices.get(k, 0) for k in FIELDS) / 1_000_000
    return round(total, 4)


def cmd_measure(args):
    totals, per_model, turns, first, last, sessions = read_usage(args.transcripts)
    line = {
        "ts": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "avatar": args.avatar,
        "task": args.task,
        "sessions": sorted(sessions),
        "turns": turns,
        "minutes": round((last - first).total_seconds() / 60, 1) if first and last else None,
        "tokens": dict(totals, total=sum(totals.values())),
        "models": sorted(per_model),
    }
    if args.pricing:
        with open(args.pricing, encoding="utf-8") as handle:
            line["est_usd"] = estimate_usd(per_model, json.load(handle))
    if turns == 0:
        line["reason"] = "no assistant usage found in the transcript(s)"
    text = json.dumps(line, separators=(",", ":"))
    print(text)
    if args.log:
        with open(args.log, "a", encoding="utf-8") as handle:
            handle.write(text + "\n")


def percentile(values, pct):
    ordered = sorted(values)
    rank = max(1, math.ceil(pct / 100 * len(ordered)))  # nearest-rank
    return ordered[rank - 1]


def cmd_report(args):
    rows = {}
    try:
        with open(args.log, encoding="utf-8") as handle:
            for line in handle:
                if line.strip():
                    entry = json.loads(line)
                    total = (entry.get("tokens") or {}).get("total")
                    if total:
                        rows.setdefault(entry.get("avatar") or "-", []).append(total)
    except OSError as err:
        fail(f"cannot read cost log {args.log}", str(err), "run `measure --log` first to create it")
    if not rows:
        print("No cost data yet. It appears after the first measured task.")
        return
    print(f"{'avatar':<12}{'tasks':>6}{'p50 tokens':>14}{'p80 tokens':>14}{'suggested cap':>16}")
    for avatar in sorted(rows):
        values = rows[avatar]
        p80 = percentile(values, 80)
        cap = int(p80 * args.ratio)
        print(f"{avatar:<12}{len(values):>6}{percentile(values, 50):>14,}{p80:>14,}{cap:>16,}")
    if min(len(v) for v in rows.values()) < 10:
        print("note: fewer than 10 tasks for some avatars; treat suggested caps as provisional.")


def cmd_check(args):
    totals, _, _, _, _, _ = read_usage(args.transcripts)
    used = sum(totals.values())
    pct = used / args.cap if args.cap else 0
    if pct >= 1:
        print(f"COST: {used:,} / {args.cap:,} tokens ({pct:.0%}). Cap reached: checkpoint progress and stop.")
        sys.exit(2)
    if pct >= args.warn:
        print(f"COST: {used:,} / {args.cap:,} tokens ({pct:.0%}). Finish the current step or checkpoint progress.")
        sys.exit(1)
    print(f"COST: {used:,} / {args.cap:,} tokens ({pct:.0%}).")


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="cmd", required=True)
    m = sub.add_parser("measure")
    m.add_argument("transcripts", nargs="+")
    m.add_argument("--avatar")
    m.add_argument("--task")
    m.add_argument("--log")
    m.add_argument("--pricing")
    r = sub.add_parser("report")
    r.add_argument("log")
    r.add_argument("--ratio", type=float, default=1.5)
    c = sub.add_parser("check")
    c.add_argument("transcripts", nargs="+")
    c.add_argument("--cap", type=int, required=True)
    c.add_argument("--warn", type=float, default=0.8)
    args = parser.parse_args(argv)
    {"measure": cmd_measure, "report": cmd_report, "check": cmd_check}[args.cmd](args)


if __name__ == "__main__":
    main()
