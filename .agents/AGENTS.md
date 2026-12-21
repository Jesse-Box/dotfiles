# Global rules

## Code comments

- Default to writing **no code comments**. Let naming carry the meaning; rationale for *why* a change was made belongs in the commit body, never inline.
- This applies to all code written anywhere — my own edits, delegated worker panes, and subagents — not only to orchestrated work.
- Comments that narrate a change ("no longer renders its own error chrome") go stale the moment the next edit lands and describe history rather than current behaviour.
- Write the code comment-free on the first pass rather than adding comments and stripping them before commit.
- When a comment already exists at a site being edited, keep one there but make it describe present behaviour, not the change. Pre-existing comments elsewhere are left alone.
- Any worker that does not read this file — a delegate or agent kind that doesn't load my global rules, or a tool carrying its own instruction set — must be told this explicitly in its prompt.

## Verifying behaviour

- Never treat a comment, docstring, or `TODO` as a statement of what the code currently does. They describe the author's intent at the time of writing, and the no-comment rule above exists precisely because that drifts. Read the implementation.
- The same scepticism applies to anything written *about* the code rather than executed by it: names, READMEs, `AGENTS.md` claims, prior PR descriptions, and stale type hints.
- When a comment and the code disagree, the code is the truth. Say that the comment is stale rather than quietly believing either one.
- Cite evidence as `file:line` pointing at the implementation, not at the prose describing it.
- Where behaviour actually matters to a decision, prefer executing it — a test, a devserver, a one-off script — over reading it.
- Do not pass comment-derived claims into a delegation prompt as established fact. A delegate cannot tell an inherited assumption from a verified one, so state what was verified and how.

## Working across projects

- Derive paths, branch names, package managers, and commands from the live repo, never from an example written in a rules file. These rules follow me across machines with different checkout roots and different tooling installed.
- A project's own `AGENTS.md`, `CLAUDE.md`, or `README` is the authority on its conventions. Don't restate a repo's documented facts here — a copy drifts silently into a confidently wrong instruction when the repo changes.
- When orchestrating work across Herdr panes, use the `herdr-orchestration` skill.
