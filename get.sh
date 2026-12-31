#!/bin/sh
# Lean Claude: one-paste installer for Mac and Linux.
# Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
#   curl -fsSL https://gymbuddyindia.com/lean.sh | sh
# Shows what it will do and asks once. Every file it edits is copied first.
set -eu
REPO=https://codeload.github.com/gymbuddyindia-hue/lean-claude/tar.gz/refs/heads/main
CFG=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
DEST=$CFG/lean-claude
STAMP=$(date +%Y%m%d-%H%M%S)
TMP=

stop() { printf '\nIt stopped: %s\nIt is safe to paste the line again. Help: hello@gymbuddyindia.com\n' "$1" >&2; exit 1; }
find_claude() {
  if command -v claude >/dev/null 2>&1; then command -v claude
  elif [ -x "$HOME/.local/bin/claude" ]; then echo "$HOME/.local/bin/claude"; fi
}
run_claude() { OUT=$("$CLAUDE" "$@" 2>&1 </dev/null) || stop "claude $* failed:
$OUT"; }
backup() { if [ -f "$1" ]; then cp -p "$1" "$1.bak-$STAMP"; echo "  Backup: $1.bak-$STAMP"; fi; }
has() { [ -f "$1" ] && grep -q "\"$2\"" "$1"; }

main() {
  CLAUDE=$(find_claude)
  printf '\nLean Claude, by GymBuddy India Software Studio\n\nThis will:\n'
  [ -n "$CLAUDE" ] || echo '  - install Claude Code, with the official installer from claude.ai'
  echo '  - add the Lean Claude plugin to Claude Code'
  echo "  - add a short block of working rules to $CFG/CLAUDE.md"
  echo '  - switch off two extras in settings.json: next-prompt guesses and the recap after a break'
  printf '\nYour own rules and settings stay. A dated copy is kept of each of those two files it changes.\n\nGo ahead? (y/n) '
  # The script itself comes in on standard input, so the answer is read from the terminal.
  answer=
  { read -r answer </dev/tty; } 2>/dev/null || true
  case $answer in [yY]*) ;; *) echo 'Nothing was changed.'; exit 0 ;; esac

  FRESH=
  if [ -z "$CLAUDE" ]; then
    FRESH=1
    printf '\nInstalling Claude Code. This can take a few minutes.\n'
    curl -fsSL https://claude.ai/install.sh | bash || true
    CLAUDE=$(find_claude)
    [ -n "$CLAUDE" ] || stop 'Claude Code did not install. See https://code.claude.com/docs/en/setup, then paste the line again.'
  fi

  printf '\nAdding the plugin\n'
  TMP=$(mktemp)
  trap 'rm -f "$TMP"' EXIT
  curl -fsSL "$REPO" -o "$TMP" || stop 'the download did not work. Check your connection.'
  mkdir -p "$DEST"
  tar -xzf "$TMP" -C "$DEST" --strip-components=1 lean-claude-main/.claude-plugin lean-claude-main/plugins || stop 'the download could not be unpacked.'
  LEAN=$DEST/plugins/lean
  # The guard version that needs no Node.js.
  cp "$LEAN/hooks/no-node/unix.json" "$LEAN/hooks/hooks.json"
  # Claude Code writes to settings.json too when it adds a plugin, so the copy is made before that.
  settings=$CFG/settings.json
  for key in lean@lean-claude promptSuggestionEnabled awaySummaryEnabled; do
    if ! has "$settings" "$key"; then backup "$settings"; break; fi
  done
  run_claude plugin marketplace add "$DEST"
  run_claude plugin install lean@lean-claude
  run_claude plugin update lean@lean-claude

  printf '\nWorking rules\n'
  file=$CFG/CLAUDE.md
  # BINMODE keeps Windows line endings as they are in Git Bash; other systems ignore it.
  if [ -f "$file" ] && grep -q '<!-- lean:start' "$file" && grep -q '<!-- lean:end -->' "$file"; then
    awk -v BINMODE=3 -v rules="$LEAN/rules.md" '
      /<!-- lean:start/ && !done { while ((getline line < rules) > 0) print line; skip = 1; done = 1 }
      !skip { print }
      /<!-- lean:end -->/ { skip = 0 }' "$file" > "$TMP"
  else
    { if [ -s "$file" ]; then cat "$file"; printf '\n\n'; fi; cat "$LEAN/rules.md"; } > "$TMP"
  fi
  if [ -f "$file" ] && cmp -s "$TMP" "$file"; then echo '  Already there.'; else backup "$file"; cat "$TMP" > "$file"; echo '  Added.'; fi

  printf '\nSettings\n'
  # Adds the two lines as text, so nothing else in the file is rewritten.
  file=$settings
  add=
  for key in awaySummaryEnabled promptSuggestionEnabled; do
    if has "$file" "$key"; then continue; fi
    add="  \"$key\": false${add:+,
$add}"
  done
  if [ -z "$add" ]; then echo '  Already set.'
  elif [ ! -s "$file" ] || [ "$(tr -d ' \t\r\n' < "$file")" = '{}' ]; then printf '{\n%s\n}\n' "$add" > "$TMP"; cat "$TMP" > "$file"; echo '  Done.'
  # Claude Code lists the plugin here only if it could read the file, so this also skips broken JSON.
  elif has "$file" lean@lean-claude && [ "$(tr -d ' \t\r\n' < "$file" | cut -c1-2)" = '{"' ]; then
    ADD=$add awk -v BINMODE=3 '!done && (i = index($0, "{")) { print substr($0, 1, i); print ENVIRON["ADD"] ","; $0 = substr($0, i + 1); done = 1; if ($0 ~ /^[ \t\r]*$/) next } { print }' "$file" > "$TMP"
    cat "$TMP" > "$file"; echo '  Done.'
  else echo '  settings.json is not plain JSON, so it was left alone.'; fi

  printf '\nLean Claude is installed.\n'
  if [ -n "$FRESH" ]; then echo 'Open a new terminal window, type  claude  and sign in with your Claude account.'
  else echo 'Open a new Claude Code session and it is on. There is nothing else to set up.'; fi
  echo 'Optional: type  /lean:setup  in Claude Code to find connectors and plugins you do not use.'
}
main
