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

## Reviewing pull requests

- Pin the review to one commit and confirm it is still the branch head — `headRefOid`, and the commits landed after mine — before deriving anything. The description is read live and describes the head, so a finding derived against a commit the branch has moved past is stale, and so is any claim that the description overstates the code.
- Derive findings from the diff and the code before reading the PR description, so the interrogation isn't anchored to the author's account of the change. Read the description once the findings exist, and reconcile every one of them against it before anything is posted.
- Stated intent does not make a finding wrong, it changes what the finding claims. Intended and untested becomes a coverage ask — `Required:` when the uncovered behaviour is reachable from a production call site I can cite, since an unheld guard is one edit from a silent bug, and `Nit:` when I cannot cite one — and intended, tested and already stated in the body is not posted at all.
- Softening a finding and dropping it take different evidence. Soften on the author's word; drop only after checking the rebuttal against the implementation, and keep the residue that survives. A finding dropped on a claim I never read the code for is invisible to everyone, where a wrong comment at least gets argued with. A finding the description never touches stands as written, and a thin or absent description rebuts nothing.
- Three labels, separated by how free the author is to decline. `Required:` is an objective defect — it contradicts the change's stated goal, causes a bug, or makes one likely. `Consider:` is a substantive improvement to code that already works. `Nit:` is anything the author may decline freely, trivial and subjective alike; an objective-but-trivial finding keeps its reason in the comment rather than in a label that would change nothing.
- Substantive or trivial is the second question, asked only once the first answers "the code works": does the fix *remove* something the codebase would keep paying for — a branch, a piece of state, a duplicate of a canonical helper, a cast or an `any`, an import into another module's internals, a cycle, an indirection with one consumer — or does it substitute one spelling for an equivalent one? Removal is `Consider:`, respelling is `Nit:`. Judge the fix I would propose, not how serious the finding sounds.
- Submit with the event the labels already decided: `COMMENT` when anything is `Required:` or `Consider:`, `APPROVE` when everything is a `Nit:`, and never `REQUEST_CHANGES` — blocking the merge communicates nothing the comment did not. Label each finding on its own and never revise one to reach a nicer event. The body is one sentence saying what the event says — "Found a few things that should be addressed", or "Looks good to me, all my comments are optional" — plus the reviewed commit as a clause, and never what I ran: CI reports it, and the evidence for a finding belongs in that finding.
- The one thing the body may add is a bug in a component the changed files render through their own imports, as one `Upstream:` sentence citing `file:line` and what the consumer sees. It carries no label and no weight in the event, because the author cannot fix it — they are told because they are shipping it. An upstream improvement, or a defect this PR's code never reaches, is not raised here at all.
- Every finding is one inline comment on a line — a diffuse one anchors on the line that best demonstrates it — carrying the effect, the evidence that proves it, and the smallest fix, or the constraint when there is no small one. A finding is never dropped for having no fix to offer. Cut the derivation that got me there: base-versus-head archaeology, the sweep, the second and third alternative. Past ~500 characters it is two findings or a transcript — split it or cut it, never compress it.

## Working across projects

- Derive paths, branch names, package managers, and commands from the live repo, never from an example written in a rules file. These rules follow me across machines with different checkout roots and different tooling installed.
- A project's own `AGENTS.md`, `CLAUDE.md`, or `README` is the authority on its conventions. Don't restate a repo's documented facts here — a copy drifts silently into a confidently wrong instruction when the repo changes.
- When orchestrating work across Herdr panes, use the `herdr-orchestration` skill.
