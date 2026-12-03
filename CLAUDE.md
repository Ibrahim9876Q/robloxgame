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
- Give each agent one self-contained task with its own files (for example agent 2: Generators
  system, agent 3: NumberFormat + BigNum, agent 4: shop UI). Tell it the exact files it owns.
- Run `wait` in the background and review each agent's diff before committing; Codex output is
  a draft until checked against AGENTS.md.

## Skills to reach for

- New gameplay feature spanning client and server -> `/roblox-dev:new-system`
- Anything with remotes, currency or purchases -> `roblox-dev:roblox-security`
- Saving/loading -> `roblox-dev:roblox-datastores`
- HUD, shop, upgrade menus -> `roblox-dev:roblox-ui`
- After writing or changing a system -> run the `roblox-dev:roblox-reviewer` agent
