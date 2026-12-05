#!/usr/bin/env bash
# Installs the "memory between chats" rules into your global Claude Code instructions
# (~/.claude/CLAUDE.md). Safe to run again: the block between the markers is replaced, not duplicated.
#
#   ./install.sh              # English rules (trigger: +m / "remember chat")
#   ./install.sh ru           # Russian rules (trigger: +з / «запомни чат»)
#   ./install.sh --uninstall  # remove the block
set -euo pipefail

lang="en"
uninstall=0
case "${1:-}" in
  ru|en) lang="$1" ;;
  --uninstall) uninstall=1 ;;
  "") ;;
  *) echo "usage: $0 [en|ru|--uninstall]" >&2; exit 1 ;;
esac

here="$(cd "$(dirname "$0")" && pwd)"
start="<!-- claude-chat-memory:start -->"
end="<!-- claude-chat-memory:end -->"
# Claude Code reads its config from CLAUDE_CONFIG_DIR when that is set, else from ~/.claude
dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
target="$dir/CLAUDE.md"
mkdir -p "$dir"
touch "$target"

# A start marker without its end marker (an edited file) would make the block removal below eat
# everything after it: stop instead and let the user fix the file.
count() { tr -d '\r' < "$target" | grep -cxF "$1" || true; }
if [ "$(count "$start")" != "$(count "$end")" ] || [ "$(count "$start")" -gt 1 ]; then
  echo "error: the markers $start / $end in $target do not pair up; fix the file by hand, nothing was changed" >&2
  exit 1
fi
cp "$target" "$target.bak"

# drop an earlier copy of the block, if any, and trailing blank lines; the temp file sits next to the
# target, so the final mv is an atomic rename
tmp="$(mktemp "$dir/.CLAUDE.md.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
awk -v s="$start" -v e="$end" '
  { line = $0; sub(/\r$/, "", line) }
  line == s { skip = 1; next }
  line == e { skip = 0; next }
  !skip     { print }
' "$target" | sed -e :a -e '/^\n*$/{$d;N;ba' -e '}' > "$tmp"

if [ "$uninstall" -eq 0 ]; then
  [ -s "$tmp" ] && printf '\n' >> "$tmp"
  { echo "$start"; tr -d '\r' < "$here/claude/memory-rules.$lang.md"; echo "$end"; } >> "$tmp"
fi
mv "$tmp" "$target"

# slash commands /remember and /recall
for s in remember recall; do
  if [ "$uninstall" -eq 1 ]; then
    rm -rf "${dir:?}/skills/$s"
  else
    mkdir -p "$dir/skills/$s"
    cp "$here/skills/$s/SKILL.md" "$dir/skills/$s/"
  fi
done

if [ "$uninstall" -eq 1 ]; then
  echo "Removed the memory block from $target and the /remember, /recall skills"
else
  echo "Installed ($lang) into $target (backup: CLAUDE.md.bak) and the /remember, /recall skills"
fi
