// Lean Claude. Copyright 2026 GymBuddy India Software Studio. MIT licence, see LICENSE.
//
// Long-session guard (UserPromptSubmit hook).
// Every message re-sends the whole conversation, so long sessions drain a plan.
// Reads the current context size from the transcript and says when it is worth
// saving and starting fresh. Never blocks a prompt; any error exits silently.
//
// Optional overrides, in the "env" block of ~/.claude/settings.json:
//   LEAN_NUDGE_TOKENS   first reminder  (default 150000)
//   LEAN_STRONG_TOKENS  firm reminder   (default 250000)
const fs = require('fs');
const os = require('os');
const path = require('path');

const STEP = 50000;            // repeat a reminder only after this much growth
const COLD_MIN = 60000;        // ignore idle gaps in sessions smaller than this
const CACHE_MS = 60 * 60e3;    // main-conversation cache lifetime on a subscription
const TAIL = 4 * 1024 * 1024;  // only read the end of the transcript

function positive(value, fallback) {
  const n = parseInt(value, 10);
  return n > 0 ? n : fallback;
}

function readTail(file) {
  const fd = fs.openSync(file, 'r');
  try {
    const size = fs.fstatSync(fd).size;
    const len = Math.min(size, TAIL);
    const buf = Buffer.alloc(len);
    fs.readSync(fd, buf, 0, len, size - len);
    return buf.toString('utf8').split('\n');
  } finally {
    fs.closeSync(fd);
  }
}

// Size and time of the last main-conversation response.
function lastUsage(file) {
  const lines = readTail(file);
  for (let i = lines.length - 1; i >= 0; i--) {
    const compacted = lines[i].includes('"compact_boundary"');
    if (!compacted && !lines[i].includes('"usage"')) continue;
    let d;
    try { d = JSON.parse(lines[i]); } catch { continue; }
    if (d.isSidechain) continue;
    if (d.subtype === 'compact_boundary') return null; // older sizes no longer apply
    let u = d.message && d.message.usage;
    if (!u) continue;
    // A turn with several passes sums them at the top level; the last pass is the real size.
    const passes = (u.iterations || []).filter((p) => p && p.type === 'message');
    if (passes.length) u = passes[passes.length - 1];
    const tokens = (u.input_tokens || 0) + (u.cache_creation_input_tokens || 0) +
      (u.cache_read_input_tokens || 0);
    if (!tokens) continue;
    return { tokens, at: Date.parse(d.timestamp) || 0, model: d.message.model || '' };
  }
  return null;
}

function windowSize(input, model) {
  const known = input.context_window && input.context_window.context_window_size;
  if (known > 0) return known;
  if (process.env.CLAUDE_CODE_DISABLE_1M_CONTEXT === '1') return 200000;
  return /-4-[0-6](\b|-)/.test(model) ? 200000 : 1000000;
}

function main() {
  const input = JSON.parse(fs.readFileSync(0, 'utf8'));
  if (input.agent_id || !input.transcript_path) return;
  // Commands such as /compact or /lean:save are already the right move.
  if (/^\s*\//.test(input.prompt || '')) return;
  const last = lastUsage(input.transcript_path);
  if (!last) return;

  const win = windowSize(input, last.model);
  const nudge = Math.min(positive(process.env.LEAN_NUDGE_TOKENS, 150000), win * 0.6);
  const strong = Math.max(nudge, Math.min(positive(process.env.LEAN_STRONG_TOKENS, 250000), win * 0.8));
  const k = Math.round(last.tokens / 1000);
  const idle = last.at ? Date.now() - last.at : 0;
  const notes = [];

  if (last.tokens >= COLD_MIN && idle >= CACHE_MS) {
    const h = idle / 3600e3;
    const gap = h < 48 ? `${h.toFixed(1)} hours` : `${Math.round(h / 24)} days`;
    notes.push(`This session sat idle for ${gap}, so its ${k}k tokens are being re-read at full price. ` +
      'Next time, run /lean:save before a long break and start fresh after it.');
  }

  if (last.tokens >= nudge) {
    const dir = process.env.CLAUDE_PLUGIN_DATA || path.join(os.tmpdir(), 'lean-claude');
    const id = String(input.session_id || 'unknown').replace(/[^\w-]/g, '');
    const file = path.join(dir, `${id}.txt`);
    let seen = 0;
    try { seen = parseInt(fs.readFileSync(file, 'utf8'), 10) || 0; } catch {}
    if (last.tokens < seen - STEP) seen = 0; // compacted or rewound since
    const crossed = last.tokens >= strong && seen < strong;
    if (!seen || crossed || last.tokens >= seen + STEP) {
      fs.mkdirSync(dir, { recursive: true });
      fs.writeFileSync(file, String(last.tokens));
      notes.push(last.tokens >= strong
        ? `This session is at ${k}k tokens and every message re-sends all of it. ` +
          'Finish the current step, then /lean:save, /clear, /lean:resume.'
        : `This session is at ${k}k tokens. When this task is done, run /lean:save, then /clear.`);
    }
  }

  if (!notes.length) return;
  const text = notes.join(' ');
  process.stdout.write(JSON.stringify({
    systemMessage: `Lean Claude: ${text}`,
    hookSpecificOutput: {
      hookEventName: 'UserPromptSubmit',
      additionalContext: `Session-length note: ${text} Do the user's request in full as normal, ` +
        'then tell the user this in one short closing line. These are commands only the user can type: ' +
        'never offer or claim to run them yourself. Do not cut the work short because of it.',
    },
  }));
}

try { main(); } catch {}
