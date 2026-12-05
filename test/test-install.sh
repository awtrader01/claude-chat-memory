#!/usr/bin/env bash
# Checks install.sh in a throw-away CLAUDE_CONFIG_DIR: install twice gives one block, uninstall restores
# the user's text, a CRLF file works, and a broken marker pair stops the installer without changes.
set -euo pipefail
here="$(cd "$(dirname "$0")/.." && pwd)"
CLAUDE_CONFIG_DIR="$(mktemp -d)"
export CLAUDE_CONFIG_DIR
trap 'rm -rf "$CLAUDE_CONFIG_DIR"' EXIT
f="$CLAUDE_CONFIG_DIR/CLAUDE.md"
start="<!-- claude-chat-memory:start -->"
fail() { echo "FAIL: $*" >&2; exit 1; }

printf '# My rules\n\nkeep this line\n' > "$f"
bash "$here/install.sh" >/dev/null
bash "$here/install.sh" ru >/dev/null
[ "$(grep -cxF "$start" "$f")" = 1 ] || fail "two installs must leave one block"
grep -q "keep this line" "$f" || fail "user text lost on install"
grep -q "Запомнить" "$f" || fail "ru rules not installed"
[ -f "$CLAUDE_CONFIG_DIR/skills/remember/SKILL.md" ] || fail "skill not copied"

bash "$here/install.sh" --uninstall >/dev/null
[ "$(cat "$f")" = "$(printf '# My rules\n\nkeep this line')" ] || fail "uninstall must restore the user's text"
[ ! -d "$CLAUDE_CONFIG_DIR/skills/remember" ] || fail "skill not removed"

printf '# CRLF rules\r\n%s\r\nold\r\n<!-- claude-chat-memory:end -->\r\ntail line\r\n' "$start" > "$f"
bash "$here/install.sh" >/dev/null
[ "$(tr -d '\r' < "$f" | grep -cxF "$start")" = 1 ] || fail "CRLF block must be replaced, not duplicated"
grep -q "tail line" "$f" || fail "CRLF text after the block lost"
grep -q "^old" "$f" && fail "old CRLF block content kept"

printf 'before\n%s\nafter the broken marker\n' "$start" > "$f"
cp "$f" "$f.orig"
if bash "$here/install.sh" >/dev/null 2>&1; then fail "a start marker without an end must stop the installer"; fi
cmp -s "$f" "$f.orig" || fail "a broken file must stay unchanged"

echo "install.sh: all checks passed"
