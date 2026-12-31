#!/bin/sh
# Lean Claude. Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
# The long-session guard for Mac and Linux without Node.js. Same behaviour as
# ../guard.js, which explains it. Never blocks a prompt.
LC_ALL=C; export LC_ALL
input=$(cat)
# Value of a text field in the hook input. Quotes inside the user's prompt are escaped, so they never match.
field() { printf '%s' "$input" | awk -v k="\"$1\":\"" '{ i = index($0, k); if (!i) next; s = substr($0, i + length(k)); o = ""
  while (length(s)) { c = substr(s, 1, 1); if (c == "\"") break; if (c == "\\") { s = substr(s, 2); c = substr(s, 1, 1) } o = o c; s = substr(s, 2) } print o; exit }'; }

case $input in *'"agent_id":"'*) exit 0 ;; esac
printf '%s' "$input" | grep -Eq '"prompt":"( |\\n|\\t|\\r)*/' && exit 0
file=$(field transcript_path)
[ -f "$file" ] || exit 0
id=$(field session_id | tr -cd 'A-Za-z0-9_-')
dir=${CLAUDE_PLUGIN_DATA:-${TMPDIR:-/tmp}/lean-claude}
state=$dir/${id:-unknown}.txt
seen=$(cat "$state" 2>/dev/null | tr -cd 0-9)
win=$(printf '%s' "$input" | sed -n 's/.*"context_window_size":\([0-9][0-9]*\).*/\1/p' | head -n 1)

out=$(tail -c 4194304 "$file" | awk -v now="$(date +%s)" -v seen="${seen:-0}" -v win="${win:-0}" \
  -v small="$CLAUDE_CODE_DISABLE_1M_CONTEXT" -v n1="$LEAN_NUDGE_TOKENS" -v n2="$LEAN_STRONG_TOKENS" '
function num(s, key,   i) { i = index(s, "\"" key "\":"); return i ? substr(s, i + length(key) + 3) + 0 : 0 }
function total(s) { return num(s, "input_tokens") + num(s, "cache_creation_input_tokens") + num(s, "cache_read_input_tokens") }
function after_last(s, key,   i, r) { r = ""; while (i = index(s, key)) { s = substr(s, i + length(key)); r = s } return r }
# Seconds since 1970 for 2026-12-31T10:00:00.000Z
function epoch(t,   y, m, d, a) {
  y = substr(t, 1, 4) + 0; m = substr(t, 6, 2) + 0; d = substr(t, 9, 2) + 0
  if (!y || !m || !d) return 0
  if (m <= 2) { y--; m += 12 }
  a = 365 * y + int(y / 4) - int(y / 100) + int(y / 400) + int((153 * (m - 3) + 2) / 5) + d - 719469
  return a * 86400 + substr(t, 12, 2) * 3600 + substr(t, 15, 2) * 60 + substr(t, 18, 2)
}
# A turn with several passes sums them at the top level; the last "message" pass is the real size.
function last_pass(s,   i, c, depth, start, obj, r) {
  r = ""
  for (i = 1; i <= length(s); i++) {
    c = substr(s, i, 1)
    if (c == "{") { if (!depth++) start = i }
    else if (c == "}") { if (!--depth) { obj = substr(s, start, i - start + 1); if (index(obj, "\"type\":\"message\"")) r = obj } }
    else if (c == "]" && !depth) break
  }
  return r
}
index($0, "\"isSidechain\":true") { next }
index($0, "\"subtype\":\"compact_boundary\"") { tokens = 0; next }
index($0, "\"type\":\"assistant\"") && index($0, "\"usage\":{") {
  u = after_last($0, "\"usage\":{"); i = index(u, "\"iterations\":["); t = 0
  if (i) { p = last_pass(substr(u, i + 14)); if (p != "") t = total(p); else t = total(u) } else t = total(u)
  if (!t) next
  tokens = t; at = epoch(after_last($0, "\"timestamp\":\""))
  model = $0; i = index(model, "\"model\":\""); model = i ? substr(model, i + 9, 60) : ""; sub(/".*/, "", model)
}
END {
  if (!tokens) exit
  if (!(win > 0)) win = (small == "1" || model ~ /-4-[0-6]([^0-9A-Za-z_]|$)/) ? 200000 : 1000000
  nudge = int(n1) > 0 ? int(n1) : 150000; if (nudge > win * 0.6) nudge = win * 0.6
  strong = int(n2) > 0 ? int(n2) : 250000; if (strong > win * 0.8) strong = win * 0.8
  if (strong < nudge) strong = nudge
  k = int(tokens / 1000 + 0.5); idle = at ? now - at : 0; msg = ""; save = 0
  if (tokens >= 60000 && idle >= 3600) {
    h = idle / 3600; gap = h < 48 ? sprintf("%.1f hours", h) : int(h / 24 + 0.5) " days"
    msg = "This session sat idle for " gap ", so its " k "k tokens are being re-read at full price. Next time, run /lean:save before a long break and start fresh after it."
  }
  if (tokens >= nudge) {
    if (tokens < seen - 50000) seen = 0
    if (!seen || (tokens >= strong && seen < strong) || tokens >= seen + 50000) {
      save = tokens
      msg = msg (msg == "" ? "" : " ") (tokens >= strong \
        ? "This session is at " k "k tokens and every message re-sends all of it. Finish the current step, then /lean:save, /clear, /lean:resume." \
        : "This session is at " k "k tokens. When this task is done, run /lean:save, then /clear.")
    }
  }
  if (msg != "") printf "%d %s\n", save, msg
}' 2>/dev/null)
[ -n "$out" ] || exit 0
save=${out%% *}; text=${out#* }
if [ "$save" -gt 0 ]; then mkdir -p "$dir" 2>/dev/null && printf %s "$save" > "$state"; fi 2>/dev/null
printf '{"systemMessage":"Lean Claude: %s","hookSpecificOutput":{"hookEventName":"UserPromptSubmit","additionalContext":"Session-length note: %s Do the user'"'"'s request in full as normal, then tell the user this in one short closing line. These are commands only the user can type: never offer or claim to run them yourself. Do not cut the work short because of it."}}' "$text" "$text"
exit 0
