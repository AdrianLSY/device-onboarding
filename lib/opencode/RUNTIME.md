# Shared skills in OpenCode

The department owns the canonical workflow. This bridge changes how OpenCode loads
it and calls tools; it leaves the source files, Claude/Codex configuration, and
authorization boundaries unchanged.

## Skills and commands

The installed skill ID and slash command are both `department-skills:skill-name`.
Load that exact ID with the `skill` tool. A workflow's unqualified sibling skill
name belongs to its department unless it explicitly names another one. For an
external skill, discover the registered ID rather than guessing. User-invoked
skills retain their `disable-model-invocation` setting.

Read supporting files relative to the **canonical** `SKILL.md`, resolving links
before running scripts. The generated wrapper contains paths, not a copied
workflow; source changes are available on the next read.

## Tools and permissions

Map capabilities to the actual tools in this session:

- Claude `Read`, `Grep`, `Glob`, `Bash`, and file edits become OpenCode's read,
  grep, glob, shell, and patch tools.
- Claude `Agent`/`Task` becomes the native `subagent` tool when delegation is
  requested by the user or the loaded workflow. Give fresh workers complete
  briefs and explicit working directories. Resume the returned `sessionID` for
  follow-ups.
- Calls described as `mcp__…` use the connected OpenCode connector. Discover the
  exact tool names and schemas with Code Mode `search`; call only discovered
  tools. A missing connector is a blocker, not permission to invent a tool.
- Browser work uses this app's browser tools after loading the browser skill.
- Discover OpenCode session and worktree tools in Code Mode. For API-only
  operations, use `opencode api` and the documented API contract.

Claude settings, hooks, plugin manifests and permission files do not configure
OpenCode. Follow the current tool permissions. OAuth sign-in belongs to the user
through `/mcps`; never copy another client's tokens or put secrets in config,
prompts, tickets or logs.

Workers inherit the current model. Set a different model only when the user
explicitly chooses one, using an exact ID returned by the models tool. A model
table from a different runtime is reference, not authority to override that rule.

Native subagents and background tools notify the parent when ready. Start them,
keep working on independent tasks or end the turn, and handle their notification;
there is no polling or sleeping loop. A missing capability is reported explicitly.
