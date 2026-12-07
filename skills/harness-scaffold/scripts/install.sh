#!/bin/bash
# Install the harness template into a project without overwriting anything.
#   bash install.sh <target>
# Exit 0: installed, `make setup` and `make check` passed.
# Exit 1: error (nothing usable installed, or the check failed).
# Exit 3: installed, but files the project already had need a manual merge (listed); `make check` not run.
set -u
SRC="$(cd "$(dirname "$0")/../template" && pwd)"
T="${1:-}"
fail() { printf 'WHAT: %s\nWHY: %s\nFIX: %s\n' "$1" "$2" "$3" >&2; exit 1; }

[ -n "$T" ] || fail "no target folder given" "install.sh needs the project to install into" "bash install.sh <target>"
[ -d "$T" ] || fail "target folder $T does not exist" "the harness is installed into an existing project" "create it first (mkdir -p $T) or check the path"
command -v jq >/dev/null 2>&1 || fail "jq is missing" "the harness hooks and tests need jq" "install jq (brew install jq / apt install jq), then rerun"
T="$(cd "$T" && pwd)"

# Files the project already has (and that differ) are kept; remember them before copying.
CLASHES=""
while IFS= read -r f; do
  rel="${f#$SRC/}"
  if [ -e "$T/$rel" ] && ! cmp -s "$f" "$T/$rel"; then CLASHES="$CLASHES $rel"; fi
done <<EOFILES
$(find "$SRC" -type f)
EOFILES

# BSD cp -n exits 1 when it skips an existing file, so the exit code is not trusted; key files are checked instead.
cp -Rn "$SRC/." "$T/" 2>/dev/null || true
for k in kernel/hooks/guard.sh kernel/guardrails.json scripts/verify-feature.sh scripts/test-avatars.sh avatars/work/avatar.json tests/run.sh; do
  [ -e "$T/$k" ] || fail "copy incomplete: $k missing in $T" "the copy from $SRC did not finish" "check disk space and permissions, then rerun (existing files are never overwritten)"
done

MANUAL=""
S="$T/.claude/settings.json"
case " $CLASHES " in
  *" .claude/settings.json "*)
    if jq -e 'has("hooks") | not' "$S" >/dev/null 2>&1; then
      # No hooks of its own (typically only enabledPlugins): add the template's; the project's keys win.
      jq -s '.[1] * .[0]' "$S" "$SRC/.claude/settings.json" > "$S.tmp" && mv "$S.tmp" "$S" \
        || fail "could not merge $S" "jq failed on the existing settings file" "check that $S is valid JSON"
      echo "merged: .claude/settings.json (template hooks added, your settings kept)"
    else
      MANUAL="$MANUAL .claude/settings.json"
    fi ;;
esac
for c in $CLASHES; do
  [ "$c" = ".claude/settings.json" ] && continue
  MANUAL="$MANUAL $c"
done

if [ -n "$MANUAL" ]; then
  echo "Installed. These files already existed and were kept; merge them by hand (see the scaffold skill's clash table):"
  for m in $MANUAL; do echo "  - $m"; done
  echo "Then run: cd $T && make setup && make check"
  echo "Until .claude/settings.json has the template's hooks, the hook-registration tests fail; that is expected."
  exit 3
fi

cd "$T" && make setup && make check || fail "make check failed in $T" "an installed file or tool does not work here" "read the failing test names above; rerun bash tests/run.sh <phase> for one group"
