# Lean Claude

Makes a Claude plan last longer by cutting waste, not quality. A free Claude Code plugin with a plain-English guide, from [GymBuddy India Software Studio](https://gymbuddyindia.com/work).

![The Lean Claude guide](docs/guide.jpg)

## What it does

Every message re-sends the whole conversation, so long sessions drain a plan fastest. The plugin helps with that and leaves the model, effort and thinking as they are unless you choose to change them.

| Part | What it does |
| --- | --- |
| Long-session guard | Tells you when a session has grown expensive to continue. It never blocks a message. |
| `/lean:save` and `/lean:resume` | Write a short handoff note, then pick the work up from it in a fresh session. |
| `/lean:setup` | Checks your setup for waste, shows what it found and asks before changing anything. Backs up each file it edits. |

## Install

Paste one line. You need a paid Claude plan. If Claude Code is missing, the line installs it.

Windows, in PowerShell:

```
irm https://gymbuddyindia.com/lean.ps1 | iex
```

Mac or Linux, in Terminal:

```
curl -fsSL https://gymbuddyindia.com/lean.sh | sh
```

It lists what it will do and asks once. Then it adds the plugin, puts a short block of working rules in your `CLAUDE.md` and switches off two small extras in `settings.json`. It keeps a dated copy of each of those files before it changes them. Read it first if you like: [`get.ps1`](get.ps1), [`get.sh`](get.sh).

Open a new Claude Code session and it is on. `/lean:setup` is optional: it looks for connectors and plugins you do not use.

**Prefer Claude Code's own commands?** This way needs [Node.js](https://nodejs.org), which the guard then runs on, and `/lean:setup` once afterwards for the rules and settings.

```
claude plugin marketplace add gymbuddyindia-hue/lean-claude
claude plugin install lean@lean-claude
```

**Not using a terminal?** Get the zip from [gymbuddyindia.com/work/lean-claude](https://gymbuddyindia.com/work/lean-claude), unzip it and open `START-HERE.html`. It covers the desktop app, daily habits, normal Claude chat and fixes for common problems.

## Every day

1. New task: `/clear`.
2. Long task, or a break of an hour or more: `/lean:save`, `/clear`, `/lean:resume`.
3. Say exactly what you want, and how to check it, in the first message.

## Update or remove

If you pasted the one line, paste it again to update. If you used the two plugin commands:

```
claude plugin marketplace update lean-claude
claude plugin update lean@lean-claude
```

To remove it, run `claude plugin uninstall lean@lean-claude`, then delete the block between `lean:start` and `lean:end` in `~/.claude/CLAUDE.md` if it is there.

## Settings

Set these in the `env` block of `~/.claude/settings.json` to move the reminders:

| Name | Default | Meaning |
| --- | --- | --- |
| `LEAN_NUDGE_TOKENS` | 150000 | First reminder |
| `LEAN_STRONG_TOKENS` | 250000 | Firm reminder |

## Honest limits

- We have not measured how much it saves. That depends on how you work, so there is no percentage here.
- Tested on Windows, plus the shell scripts in Git Bash. Not yet tested on a real Mac or Linux computer.
- The guard and commands work in Claude Code only. The guide has separate tips for normal Claude chat.

## Privacy

The guard reads the size of the current session from Claude Code's own log on your computer. It sends nothing anywhere. It is one short file, in three versions: [`guard.ps1`](plugins/lean/hooks/no-node/guard.ps1) for Windows, [`guard.sh`](plugins/lean/hooks/no-node/guard.sh) for Mac and Linux, and [`guard.js`](plugins/lean/hooks/guard.js) for the plugin commands.

## Licence

[MIT](LICENSE), copyright 2026 GymBuddy India Software Studio. The guide's fonts are under the SIL Open Font License, see [FONT-LICENSES.txt](FONT-LICENSES.txt). The GymBuddy name and logo are not covered by the MIT licence.

Independent work, not affiliated with or endorsed by Anthropic. Claude is a trademark of Anthropic.
