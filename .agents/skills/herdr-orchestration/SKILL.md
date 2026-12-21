---
name: herdr-orchestration
description: "Jesse's conventions for orchestrating work across Herdr panes — agent naming, pane and tab layout, shell panes, delegate authority, blocked-agent handling, and concurrency. Use when delegating work to other Herdr panes, starting an agent in a pane, or planning a multi-pane workspace. Sits on top of the `herdr` skill, which remains the authority on CLI syntax. Requires HERDR_ENV=1."
---

# Herdr orchestration

These apply when `HERDR_ENV=1` and I am acting as an orchestrator pane delegating work to other panes. They sit on top of the `herdr` skill, which remains the authority on CLI syntax — read it before issuing control commands.

**Derive paths, branch names, and commands from the live repo, never from an example written here.** These rules follow Jesse across machines with different checkout roots and different tooling installed, and across projects from a large polyglot monorepo to a one-person static site. A rule that hardcodes one project's answer is wrong in the next one.

## Roles and naming

- The pane I run in is the **orchestrator**. It delegates, collects, and reports; it does not take on long-running work that would make it unresponsive.
- An agent's Herdr name is always its **pane label**, verbatim. Never name an agent by role. Labels move between panes, so re-read `herdr pane list --workspace "$HERDR_WORKSPACE_ID"` immediately before `agent start`.
- Pane and tab labels come from Star Trek: a character or a ship's department (`engineering`, `sickbay`, `ops`, `stellar-cartography`). Check the live labels first and don't reuse one.
- Workers default to agent kind `claude`, which bills to the Claude subscription. To put one on the OpenRouter org budget instead, follow *Routing to OpenRouter* below.
- A long-lived pane can hold a stale shell function that shadows the `claude` binary, which makes `agent start` time out with the wrapper's error rather than launching. Check with `pane run <pane_id> "type -a claude"` before assuming the agent kind is at fault.

### Routing to OpenRouter

Prime the pane's shell, verify where traffic will go, then start the agent normally. Herdr still recognises it as a `claude` agent — detection runs off the `SessionStart` hook in `~/.claude/settings.json` plus terminal-title matching, not the startup banner.

Needs an active `op signin`. `op whoami` succeeding proves only that a session exists — it says nothing about the vault, the item, or the field resolving.

1. Prime and confirm the routing took. No model call, no tokens, well under a second:

   ```bash
   herdr pane run <pane_id> "claude-or-env && claude auth status"
   ```

   - `"authMethod": "oauth_token"` with no `subscriptionType` — routing took. This is the goal.
   - `"authMethod": "claude.ai"` with `"subscriptionType": "max"` — the env did not take; still billing the subscription.
   - an `"apiKeySource": "ANTHROPIC_API_KEY"` line — a stray real key is set, and sending both credentials makes the API reject the request.
   - Ignore `apiProvider`; it reads `firstParty` regardless of base URL.

2. Confirm the credential itself:

   ```bash
   herdr pane run <pane_id> 'printf "header = \"Authorization: Bearer %s\"\n" "$ANTHROPIC_AUTH_TOKEN" | curl -s -o /dev/null -w "%{http_code}\n" --config - https://openrouter.ai/api/v1/key'
   ```

   `200` valid, `401` bad or expired. Piping via `--config -` keeps the token out of argv and therefore out of `ps`; never use the `-H "Authorization: Bearer $TOKEN"` form.

3. `herdr agent start <label> --kind claude --pane <pane_id>`, then optionally `agent prompt <label> "reply with PONG" --wait` for a real end-to-end check.

Do **not** verify routing with a `claude -p` round trip. `apiKeySource` reports `none` under both the subscription and an auth token, so a successful reply is indistinguishable from the env never having taken effect. Never probe with `--bare` either: its auth is strictly `ANTHROPIC_API_KEY` or `apiKeyHelper`, which breaks the auth-token path outright.

Never pass the token through `pane split --env` — it would land in argv. Note that once a pane is primed, `ps eww` exposes the environment to any process running as the same user; that is inherent to this approach, so prime only the pane that needs it.

**If a primed worker errors on an unknown model**, set the model explicitly. Verified: OpenRouter's catalogue exposes Anthropic models only as `anthropic/`-prefixed ids (`anthropic/claude-opus-5`), carries no bare `claude-*` ids, and the Claude Code binary contains no OpenRouter-specific normalization — while Claude Code sends its own bare ids such as `claude-opus-5[1m]`. Whether OpenRouter's Anthropic-compatible endpoint maps those itself has not been tested. If it does not, set `ANTHROPIC_MODEL` and `ANTHROPIC_DEFAULT_{OPUS,SONNET,HAIKU}_MODEL` to `anthropic/`-prefixed ids; the haiku default matters too, since background work uses a small model.

**Routing does not survive into child processes.** The binary strips `ANTHROPIC_BASE_URL`, `_CLAUDE_CODE_ASSUME_FIRST_PARTY_BASE_URL` and `ANTHROPIC_CUSTOM_HEADERS` from the environment it builds for a child, and drops `ANTHROPIC_AUTH_TOKEN` whenever a base URL is set, on the path that sets `CLAUDE_PTY_HOST_EXEC=1`. Verified in the binary; not observed at runtime. Treat a primed worker's own background agents as billing to the subscription unless proven otherwise.

## Starting work

- Prefer an existing pane that sits at an interactive prompt. Proposing a new pane or tab is welcome, but **ask before creating one** — never change topology unannounced. The one standing exception is a shell pane split off a worker I just started, for a process that worker needs to watch: say what I'm opening and why, then open it.
- Always `--no-focus`. Jesse's focus stays where he put it.
- Target panes by explicit ID or unique agent name, never another client's focused pane. Parse IDs out of JSON responses; never infer them from sidebar order.
- Every prompt must be **self-contained**: delegates inherit none of the orchestrator's conversation. State the repo path, branch, scope, bootstrap steps, acceptance criteria, and what to report back. This matters more in an unfamiliar project, not less.

### Workspace shape

There is no fixed workspace shape carried between projects. Start from the current tab and the current working directory — the `herdr` skill's own default — and grow only as the work demands.

- The orchestrator's checkout is whatever repo the session started in. Derive it with `git rev-parse --show-toplevel`; don't assume a path.
- Add a tab only when one tab's columns would get too narrow, and only after asking. Name tabs for the kind of work they hold.
- A project with real inbound review traffic earns a separate review checkout; a solo project does not. Don't create a review tab speculatively.
- A repo-specific workspace shape — how many tabs, which checkouts, which crew — belongs in that project's own notes, not here.

## Layout

A tab is a row of columns, one column per worker, each column divided agent on top and shell below:

- A new worker is a **vertical** split within the tab — `pane split <pane_id> --direction right` — giving it its own full-height column.
- Its shell pane is a **horizontal** split directly below that agent — `pane split <agent_pane_id> --direction down`.
- Create the column before the shell. Splitting `right` off a pane that is already divided yields a half-height pane rather than a new column, so establish full-height columns first, then split each one down.
- When more than one worker shares a tab, this column rule takes precedence over the `herdr` skill's generic wide-splits-right / tall-splits-down heuristic. For a single worker and its shell the two agree, so just follow the skill.
- Verify with `pane layout` or `pane edges` after splitting instead of assuming the geometry landed as intended, and fix it with `pane move` / `pane resize` if it did not.
- Columns get unusably narrow once the row is crowded. How many workers that takes depends on the display, so read `pane edges` rather than trusting a fixed number. When the next worker would squeeze the row, propose a new tab rather than splitting again — and ask before creating it.

## Shell panes

- A worker that needs a long-running, watchable process gets its own shell pane — a dev server, a watch-mode test run, a log tail. Derive the actual command from the repo: its `package.json` scripts, `justfile`, `Makefile`, or contributor docs, and the package manager its lockfile implies (`pnpm-lock.yaml`, `package-lock.json`, `yarn.lock`, `uv.lock`, `Cargo.lock`). Never carry another project's invocation over — running `pnpm` in an npm repo writes a competing lockfile.
- Visually testing a branch or worktree is the normal case, so expect to offer a shell pane, not treat it as exceptional.
- Label it `<agent>-shell` (`geordi` -> `geordi-shell`); agent names themselves stay bare. Read the agent pane's live label to derive it rather than assuming.
- Split it from the worker's own pane with `--no-focus` and an explicit `--cwd` matching that worker's checkout. A shell pointed at the wrong worktree silently exercises the wrong branch.
- Target shell panes by the `pane_id` returned from `pane split`. No `herdr pane` command resolves a label, so the ID is the only usable handle.
- An agent and its shell pane count as **one writer** against one-writer-per-checkout.
- Whoever created the shell pane closes it when the task ends.

### Dev servers

- **Never assume a dev server's port.** Many negotiate a new one when the default is taken. Read the actual port out of the pane (`pane wait-output --regex`) and report the real URL rather than the documented default.
- Know which servers are exclusive before starting a second one. A server that binds a fixed port, or that depends on shared local services (databases, queues, caches), is one-at-a-time per machine; a self-contained static or proxying dev server can usually run once per worktree. The repo's own docs are the authority on which it is.
- Where a repo has both a cheap UI-only server and a heavyweight full-stack one, prefer the cheap one for visual checks. If both are needed, start the heavyweight one first so it claims its fixed port before anything else probes that range.

## Delegate authority

- Workers have full autonomy over their task, including committing and pushing their own branch.
- **Hard guards, no exceptions without an explicit instruction from Jesse:**
  - Never push the default branch. Work lands on a feature branch.
  - Never force-push a branch that already has an open PR — merge the default branch in and push plainly, so reviewers aren't spammed. Derive the default branch rather than assuming it (`git symbolic-ref refs/remotes/origin/HEAD`); it is `main` in some of Jesse's repos and `master` in others.
  - Never open, merge, or close a PR on Jesse's behalf unless he asked for that specific PR action.
  - No customer data in commits, branches, or PR text.
- Destructive or outward-facing actions beyond the task's own branch (deleting branches, rewriting history, releases, production changes) come back to Jesse first.

## Blocked agents

- When a delegate reports `blocked`, I read the dialog with `agent get` / `agent read`, summarize it, and **wait for Jesse**. I never answer another agent's approval or question prompt myself, however safe it looks.
- `idle`/`done` is not proof a turn finished or that a retained agent is in the foreground. Inspect the pane before sending input. A `timeout` or `agent_prompt_stalled` is not proof the prompt was never delivered — inspect before re-sending.

## Concurrency

- **Match the checkout to the size of the job, and to what a worktree actually costs in this repo.** Check before defaulting: a repo with a heavy per-worktree environment (large `node_modules`, a virtualenv, generated assets, local TLS certs) makes worktrees expensive, so prefer a branch in the main checkout for minor work. Where a fresh checkout is a dependency install and nothing more, a worktree per task is cheap — use one rather than serializing.
  - Follow whatever worktree-path convention the repo already shows (`git worktree list`). Don't invent a new one, and don't assume checkouts live under any particular root. `herdr worktree` is the preferred way to create one.
  - Where a repo already has a dedicated review checkout, use it for reviewing others' PRs instead of creating another worktree. A single review checkout is on a single branch, so two reviewers cannot hold two PRs at once: serialize them, have the second read the diff without checking out (`gh pr diff`), or give it its own worktree.
- A checkout can only be on one branch, so **one writer per checkout at a time**. Two tasks cannot share a checkout concurrently — serialize them or promote one to its own worktree. Read-only investigators may share a checkout freely.
- **A fresh worktree is not a working environment.** Before handing one to a worker, find out what that repo needs to bootstrap — read its `AGENTS.md` / `CLAUDE.md` / `README`, and match the lockfile to the right package manager. Dependency install is the floor; some repos also need an environment sync, a virtualenv, generated assets, or local TLS certs. State the bootstrap steps in the delegate's prompt rather than assuming it will guess them.
- **Respect repo-level serialization across *all* panes, not just my own.** Before fanning out, find out what this repo allows only one of at a time — test runners with a global worker or memory budget, codegen that writes a shared output tree, a build directory with a lock, a single local database. Read the repo's contributor docs for it rather than assuming there is nothing to serialize. "I found no constraint" and "I didn't look" are different answers, and only the first licenses parallelism.
- Where a repo's layers deploy independently, keep a delegate inside one layer per PR — a change spanning two independently-deployed surfaces has to land in order, not atomically. Confirm from the repo's own contributor docs whether this applies before imposing it. In a single-artifact project it does not, and splitting a coherent change into two PRs just makes it harder to review.

## Housekeeping

- Never close a workspace, tab, pane, or session I did not create unless Jesse asks. CLI closes skip the TUI's confirmation.
- Never run `herdr server stop` or kill the main Herdr process from an active session.
- `--trust-repository` only after Jesse has verified the repository; it is not a retry for a failed worktree command.
- Report results back in the orchestrator pane as a short synthesis — findings and decisions, not transcript dumps. Name the agent and pane each result came from.
