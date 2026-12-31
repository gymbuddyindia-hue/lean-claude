#!/bin/sh
# Lean Claude. Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
# Installs the "lean" plugin for Claude Code on this computer.
set -e
echo "Lean Claude by GymBuddy India Software Studio"
SRC=$(cd "$(dirname "$0")" && pwd)
DEST="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/lean-claude"
if command -v claude >/dev/null 2>&1; then CLAUDE=claude
elif [ -n "$CLAUDE_CODE_EXECPATH" ]; then CLAUDE=$CLAUDE_CODE_EXECPATH
else echo "Claude Code was not found. Install it first, or see part 2 of START-HERE.html."; exit 1; fi

if [ "$SRC" != "$DEST" ]; then
  mkdir -p "$DEST"
  cp -R "$SRC/.claude-plugin" "$SRC/plugins" "$DEST/"
fi
"$CLAUDE" plugin marketplace add "$DEST"
"$CLAUDE" plugin install lean@lean-claude
command -v node >/dev/null 2>&1 || echo "NOTE: Node.js is missing. Install it from https://nodejs.org or the long-session guard cannot run."
echo
echo "Installed. Open a NEW Claude Code session and type:  /lean:setup"
