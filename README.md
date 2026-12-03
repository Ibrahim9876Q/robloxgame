# robloxgame

A Roblox incremental (idle) game. Built with Luau and [Rojo](https://rojo.space). Project rules
for contributors and AI agents are in [AGENTS.md](AGENTS.md).

## Development

1. Install the toolchain: `rokit install`
2. Start syncing: `rojo serve`
3. In Roblox Studio, connect with the Rojo plugin.

## Structure

- `src/shared` → ReplicatedStorage/Shared — types, config, pure utilities, effects
- `src/server` → ServerScriptService/Server — authoritative game systems
- `src/client` → StarterPlayerScripts/Client — rendering, input, UI
- `assets/` — source art (textures, icons, models); not synced
- `tests/` — Lune unit tests

## Checks

`scripts/check.ps1` runs the strict type check (luau-lsp), lint (Selene) and format check
(StyLua). CI runs the same on every push.
