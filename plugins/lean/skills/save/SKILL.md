---
name: save
description: Save this session to a short handoff file so a fresh session can carry on.
disable-model-invocation: true
argument-hint: "[optional: what to focus on]"
---

<!-- Lean Claude. Copyright 2026 GymBuddy India Software Studio. -->

# Save the session

Write a handoff that lets a fresh session continue with nothing re-explained and nothing re-discovered.

1. Work from what is already in this conversation. Do not re-read files. If this is a git repo, one `git status --short` is fine.
2. Write to `~/.claude/handoffs/YYYY-MM-DD-HHMM-<short-topic>.md` (create the folder if needed):

```markdown
# <topic>
Folder: <absolute working directory>
Saved: <date and time>

## Goal
What the user wants and why, with any limits or preferences they stated.

## Done and checked
Each finished item, with the evidence (test passed, output seen).

## Done but not checked

## Failed or ruled out
What was tried and the exact reason it did not work.

## Decisions
Each decision and its reason, so it is not reopened.

## Files that matter
Path, and what it is or what changed in it.

## Open questions

## Exact next step
The one thing to do first, specific enough to start at once.
```

3. Keep every fact the next session would otherwise have to rediscover: exact names, paths, commands, numbers, error text. Leave out the story of how we got there. Drop empty sections. Usually under 80 lines, but completeness beats length.
4. Never write passwords, keys or tokens into the file. Say where they live instead.
5. Finish with the file path and: "Now run `/clear`, then `/lean:resume`." In the desktop app, opening a new session in the same folder and running `/lean:resume` works too.

Extra focus from the user, if any: $ARGUMENTS
