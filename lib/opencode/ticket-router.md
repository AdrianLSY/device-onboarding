# Ticket router: OpenCode adapter

Read the current canonical `software-skills` ticket-router workflow named by the
installed skill wrapper. It owns ticket content, routing, verification, signing,
follow-up scope, and closure. This adapter replaces its Claude-specific session
lifecycle, ledger ownership, model controls, context reporting, and hooks.

**Activation:** only an explicit request to become a router starts one. Installing,
checking, or explaining the skill does not activate it. The command
`/software-skills:ticket-router` is an activation request.

## Start

1. Use the personal vault named by the wrapper for router state. If this chat is
   in a code repo, keep that repo as its working directory: use explicit absolute
   vault paths for state and explicit repo paths in worker briefs. Startup does
   not move the user's session or change another router's ledger.
2. Obtain this chat's trusted `ses_…` ID and title from the OpenCode session
   tools or API. If the ID is unavailable, report that blocker before creating
   state. Set a generated title to `👑 <request title>` with `session_rename`;
   preserve a user-set title unless they approve changing it.
3. Use a separate ledger and outcomes file for this OpenCode session:
   `coordination/ticket-router-opencode-<sessionID>.md` and
   `coordination/ticket-router-opencode-<sessionID>-outcomes.md`. Create them from
   the canonical templates only on activation. Ledger-only IDs are
   `OC-<sessionID>-<n>`, with a counter in this ledger. They never claim Claude's
   `L-<n>` or Codex's `C-L-<n>` counter.
4. Reconcile this ledger's recorded child sessions and Linear issues. When
   needed, the documented `GET /api/session?parentID=<sessionID>` lists linked
   workers; `GET /api/session/active` reports current execution, not whether a
   worker was deleted. A missing worker is an explicit mismatch; inspect its
   branch/worktree and settle ownership before replacing it.
5. Discover Linear tools, confirm the workspace, live teams, and status names.
   Every issue carries `Router ledger: <vault-relative ledger path>` immediately
   before `Filed by ticket-router.`. Adopt only this ledger's exact owner marker.
   Leave other routers' issues and ledgers alone. If Linear needs sign-in, tell
   the user to open `/mcps`, select `linear`, and sign in. Keep unfiled requests
   queued with their pending issue text; do not start workers for unfiled issues.
6. Read the canonical model table as reference and this ledger's outcomes. Workers
   inherit the active model unless the user explicitly selects another; record
   the actual selection. Leave the department's Claude model table unchanged.
   Report open counts, ownership mismatches, and actual blockers. Context usage
   is `unavailable` unless the runtime reports it; account limits are not context
   usage.

Done when this session owns its ledger, every recorded worker is reconciled or
flagged, and the user knows whether Linear is ready.

## Workers and relays

Use OpenCode's native asynchronous `subagent` tool with `agent: general`. Pass the
complete canonical worker brief, resolved canonical support paths, ticket and
ledger IDs, and the repo's absolute working directory. Retain the signing and
verification requirements, but replace Claude session/browser calls with the
OpenCode capabilities in `RUNTIME.md`.

For code work, give the worker an isolated Git worktree before edits. A subagent
shares the filesystem and does not create isolation by itself. Use managed
worktree tools in the target repo's location when available; otherwise inspect
that repo's existing worktrees and use an explicit, non-destructive Git worktree
creation. Run each command in the assigned directory. Serialize overlapping
vault or operation writes.

Record the returned child `sessionID`, worktree, branch and actual model in the
ledger. Send a running or idle worker a follow-up by calling `subagent` with that
same `sessionID`. Worker notifications wake the router automatically. Keep
working on independent routing or end the turn; never poll, sleep, launch a
watchdog, or substitute an external agent process. There are no Claude Desktop
cards, permission modes, or Desktop handovers in this runtime.

The user talks to the router. Workers return their questions and stop; relay the
answer back to the same worker. Browser sign-in remains a user action in the
app's browser pane. A background notification does not authorize unrelated new
tickets or external actions.

## Verify, close and recover

Apply the canonical independent PR, signature and operation checks before
reporting success. Keep shared-file edits scoped with the canonical
`scripts/own-commit.sh` where applicable, preserving all concurrent work. Follow
the vault's actual sync rules; a dirty tree or failed fast-forward is reported,
not reset or silently stashed. Setup never commits or pushes unrelated changes.

Closed tickets leave this ledger; record evidence in its outcomes file and the
vault's log as the canonical workflow requires. Archive a worker only on the
user's request, using the supported OpenCode API; leave its worktree intact
unless removal was separately authorized.

OpenCode owns its compaction. Rebuild ownership and worker state from this
ledger after compaction. Keep the ledger path, child IDs, blockers and pending
relays in the summary. Claude's `PreCompact` hooks and `get_usage` calls are not
installed or emulated, and the router never clears the conversation.
