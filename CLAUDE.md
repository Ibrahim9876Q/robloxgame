@AGENTS.md

# Claude-only notes

## Roblox Studio

- Studio is reached through the Roblox Studio MCP tools. Call `list_roblox_studios` first and
  confirm which place is open before changing anything.
- Code changes go into `src/` files (Rojo syncs them). Use Studio tools for things Rojo does not
  own: building the map, UI layout prototypes, playtesting, reading console output.
- After a gameplay change: start a playtest, check `get_console_output` for errors, then stop it.

## Codex fleet

- Five Codex accounts run as background agents through
  `C:\Users\Ibrah\.codex-fleet\fleet.ps1` (`status`, `ask <n> "..."`, `log <n>`, `result <n>`,
  `wait`, `stop`, `reset`).
- Roles: agents 1-4 write code; agent 5 is the vfx/art agent and the only one with Blender and
  Roblox Studio access (paid generators and Roblox uploads are disabled for it). Its MCP servers
  run outside the Codex sandbox (`"trustMcp": ["5"]` in fleet.json, approved by the user).
  Blender must be open with the MCP addon's server started, and Studio open with the place,
  before giving agent 5 a task. Don't drive Blender or Studio myself while agent 5 is using them.
- Default model is `gpt-6.2-sol` at `high`. Pick effort per task with `-Effort`:
  - `low`: renames, text/colour tweaks, formatting, quick checks
  - `medium`: one small UI screen or controller, tuning an existing effect
  - `high` (default): normal systems (generators, upgrades, shop, new effects)
  - `xhigh`: saving/DataStores, ProcessReceipt purchases, rebirth reset logic, BigNum math,
    anything where a bug loses player progress or money
  - `max`/`ultra`: only for a bug that `high`/`xhigh` already failed to fix
- Give each agent one self-contained task with its own files (for example agent 2: Generators
  system, agent 3: NumberFormat + BigNum, agent 4: shop UI). Tell it the exact files it owns.
- If an agent hits its usage limit, the watchdog resumes the same agent and thread when that
  account's limit resets (it never moves work to another account). `status` shows usage left
  and when a waiting agent will continue; `stop <n>` cancels it.
- Run `wait` in the background and review each agent's diff before committing; Codex output is
  a draft until checked against AGENTS.md.
- Keep agent usage low: write briefs from `~/.codex-fleet/prompts/_template.md` (exact file lists,
  point at `docs/MAP.md`, 5-line report), use `-New` for each new task instead of continuing long
  threads, default to `medium`/`high`, and don't make every agent read the whole PHASE doc, notes and
  screenshots. `fleet.json` caps tool output (6000) and compacts history at 150k tokens.

## Skills to reach for

- New gameplay feature spanning client and server -> `/roblox-dev:new-system`
- Anything with remotes, currency or purchases -> `roblox-dev:roblox-security`
- Saving/loading -> `roblox-dev:roblox-datastores`
- HUD, shop, upgrade menus -> `roblox-dev:roblox-ui`
- After writing or changing a system -> run the `roblox-dev:roblox-reviewer` agent
