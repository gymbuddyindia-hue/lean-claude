---
name: setup
description: Check this Claude Code setup for waste and fix it with the user's approval. Safe to re-run as a check-up.
disable-model-invocation: true
---

<!-- Lean Claude. Copyright 2026 GymBuddy India Software Studio. -->

# Lean setup and check-up

Remove waste from this person's Claude Code setup without lowering the quality of the work. They may be new to this: use plain words, keep it short.

Rules for this run:
- Look first, show the findings, get a yes, then change. Never change anything they did not approve.
- Before editing a file that exists, copy it to `<name>.bak-<date-time>` beside it.
- Merge into existing files. Never replace one, and never remove a setting you did not add.
- After editing JSON, parse it to prove it is valid. If it is not, restore the backup.
- Never print keys or tokens found in settings.

## 1. Look

- `claude --version`. If `claude` is not on the PATH, use the program at `$CLAUDE_CODE_EXECPATH`.
- Look at `${CLAUDE_PLUGIN_ROOT}/hooks/hooks.json`. Only if its command is `node` does the long-session guard need Node.js: then run `node --version`. If that fails, say the guard will show an error on each message until Node.js is installed from nodejs.org, and that everything else works. Offer to switch the plugin off until then.
- `~/.claude/settings.json`, and `.claude/settings.json` plus `.claude/settings.local.json` in this folder.
- Size in lines and words of `~/.claude/CLAUDE.md`, this folder's `CLAUDE.md`, and any files they import with `@`.
- `claude mcp list` and `claude plugin list`.
- Whether they write code, and in which languages. Look at this folder; if it has no code, ask.
- Ask them to run `/context` and `/usage` and tell you what stands out. You cannot run these yourself.

## 2. Show what you found

One short table: what, what it costs, the fix. List only real findings. "Already lean" is a good result.

## 3. Changes that do not affect quality

Offer these together, as one yes, leaving out any that are already done:

1. **Working rules.** Add the block in `${CLAUDE_PLUGIN_ROOT}/rules.md` to the end of `~/.claude/CLAUDE.md`. If a `lean:start` block is already there, replace only that block. If their own rules disagree with a line, theirs win: leave that line out.
2. **Background extras.** In `~/.claude/settings.json` set `"promptSuggestionEnabled": false` and `"awaySummaryEnabled": false`. These switch off the greyed-out next-prompt guesses and the recap line shown after a break. The saving is small.
3. **Tool search.** If `ENABLE_TOOL_SEARCH` is set to `false` in an `env` block, offer to remove it. That setting loads every connector's tools in full, all the time.

Then go through these one at a time, because only they know what they use:

4. **Connectors, MCP servers and plugins** they do not use: name each one and offer to turn it off. Off, not deleted.
5. **A long CLAUDE.md** (over about 200 lines): it is sent with every request. Offer to move sections needed only for some tasks into skills, word for word, leaving a one-line pointer. Show the split first. Never drop or reword a rule.
6. **Code navigation, only for people who program.** Anthropic's code intelligence plugins let Claude jump to a definition instead of searching and reading many files. Offer the one for the language they use most, from the official marketplace `claude-plugins-official`: `typescript-lsp` (TypeScript and JavaScript), `pyright-lsp` (Python), `gopls-lsp`, `rust-analyzer-lsp`, `jdtls-lsp` (Java), `csharp-lsp`, `clangd-lsp` (C and C++), `php-lsp`, `ruby-lsp`, `kotlin-lsp`, `swift-lsp`, `lua-lsp`. Each also needs its language server program installed. Say what will be installed, and check it works afterwards. Skip this if they do not program.
7. **Command-line tools over connectors.** If a connector does a job that an installed command-line tool also does (for example `gh` for GitHub), suggest the tool and offer to turn that connector off.

## 4. Trade-offs: explain, never recommend as free

Mention these only after step 3, and say plainly that each one swaps some capability for more usage. Default is no change.

- **Model.** Opus is the stronger model, Sonnet uses less of the plan. A good habit is Sonnet for routine, clear jobs and Opus for hard ones, chosen with `/model` at the start of a session. Switching in the middle re-reads the whole conversation at full price.
- **Helper model.** `"CLAUDE_CODE_SUBAGENT_MODEL": "sonnet"` in the `env` block runs most helpers on Sonnet. The built-in Explore and Plan helpers do not follow it.
- **Effort.** Leave it at the default. If they have saved `high` or `xhigh` for everyday work, tell them it uses more, and that `/effort` changes it.

If they ask about "token saver" add-ons: do not install any as part of this setup. Advertised savings have mostly not held up in independent tests, and each add-on is third-party code running on their computer.

Do not lower thinking limits, cap output, or shrink the auto-compact window. Those can hurt results.

## 5. Finish

List what changed, where each backup is, and how to undo it. Tell them to start a new session so the changes load. Then the three habits that save the most:

1. New task, new session: `/clear`.
2. Long task or a break of an hour or more: `/lean:save`, `/clear`, `/lean:resume`.
3. Say exactly what you want and how to check it, in the first message.

End with this line on its own: "Lean Claude by GymBuddy India Software Studio."
