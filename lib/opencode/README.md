# OpenCode shared skills

Expose the existing skill departments from a personal vault in OpenCode V2,
without changing the shared Claude/Codex harnesses or copying their workflows.
The bridge installs native OpenCode skill wrappers and slash commands globally,
so the same names work in a code repo or in the vault.

```sh
python3 lib/opencode/install_skills.py --vault "$HOME/Documents/personal-adrian"
python3 lib/opencode/install_skills.py --check
```

The installer remembers the vault in
`~/.config/opencode/shared-skills.json` (or under `XDG_CONFIG_HOME`). Later
bootstraps run it again through the `opencode-skills.sh` tweak. To change the
source, pass another `--vault`, or set `SKILLS_VAULT`. It reads only local
department checkouts declared by `.claude-plugin/plugin.json`; the vault's
existing department installer remains responsible for fetching updates.

Each skill gets its qualified ID, such as `software-skills:ticket-router`, and
the identical slash command, `/software-skills:ticket-router`. The router also
has `/ticket-router`; the six OpenSpec commands have `/opsx:…` aliases.
Commands run in the current session and forward arguments without shell
expansion. Changes reload automatically; `/reload` forces rediscovery.

Existing config and unmanaged skills/commands remain intact. Replaced files
and unmodified retired exports are moved to `shared-skills-backups/`, outside
discovery. Modified retired exports remain in place and are reported.
Re-running an unchanged installation writes nothing.

The router uses the OpenCode adapter in `ticket-router.md`, separate
session-owned state, and native background workers. It does not activate during
installation. Connect Linear separately:

```sh
opencode mcp add linear --global --url https://mcp.linear.app/mcp
opencode mcp list
```

Complete OAuth through OpenCode's `/mcps` interface. Skills that need other
connectors report those dependencies; this bridge does not import Claude
credentials, enable arbitrary plugin hooks, or change tool permissions.

Tests use only temporary files:

```sh
python3 -m unittest discover -s lib/opencode -p 'test_*.py' -v
```
