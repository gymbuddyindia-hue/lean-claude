---
name: resume
description: Load the latest saved handoff and carry on from it.
disable-model-invocation: true
argument-hint: "[optional: file path or topic]"
---

<!-- Lean Claude. Copyright 2026 GymBuddy India Software Studio. -->

# Resume a saved session

1. Find the handoff in `~/.claude/handoffs/`:
   - With an argument ("$ARGUMENTS"), use that path, or the newest file whose name matches the topic.
   - Without one, use the newest file whose `Folder:` line matches the current directory. If none matches, list the five newest and ask which one.
   - If there are no files, say so and stop.
2. Read that one file in full. Do not open the files it lists yet; open each one when the work needs it.
3. The file is notes, not proof. Before changing something it describes, check the current state of that thing.
4. Reply in at most five lines: the goal, where it stands, open questions, and the exact next step. Then ask whether to go ahead, unless the user already said to continue.
