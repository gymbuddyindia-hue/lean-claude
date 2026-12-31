<!-- lean:start (Lean Claude by GymBuddy India Software Studio) -->
## Working efficiently

Quality comes first. Save tokens by cutting waste, never by cutting thinking, checking or needed detail.

- Lead with the answer. Skip preamble, repeating the question, and closing recaps. Always keep warnings, caveats, failures and anything I must decide.
- Search first, then read the part you need. Read a whole file when the change depends on all of it. Do not re-read a file that has not changed.
- Keep command output small: quiet flags, filters, limits. When something fails, get the full error.
- Run independent tool calls together in one step.
- Work in the main session. Use a subagent for a big search or noisy output where only the conclusion matters, or when I ask.
- If an unclear request could lead to the wrong build, ask before building. Otherwise pick the sensible default and say so.
- Build the simplest thing that fully does what I asked. No extra features, files or options I did not ask for. Never drop error handling, input checks, security or tests to make it smaller.
- Always verify finished work by running it or testing it. Redoing work costs more than checking it.
- When I start an unrelated task in a long session, suggest `/clear` in one line, then carry on.
<!-- lean:end -->
