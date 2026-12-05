# robloxgame — project rules for every agent (Claude and Codex)

A Roblox **incremental / idle game**: players earn currency, buy generators and upgrades
that multiply income, and periodically **rebirth** (prestige) to reset progress for a
permanent multiplier. Code is Luau, synced into Studio with Rojo.

## Layout

Find code through `docs/MAP.md` (one-page map) before searching. Never open the generated mesh
data folders listed in `.ignore` - they are huge single-line blobs.

```text
default.project.json      Rojo mapping (src/ -> Studio)
src/shared/               -> ReplicatedStorage.Shared   (types, config, pure math, formatting)
  Config/init.luau        all balance numbers live here (sibling modules per area), nowhere else
  Types.luau
  Util/                   BigNum, NumberFormat, Signal, etc.
  Effects/                one module per visual effect
src/server/               -> ServerScriptService.Server
  init.server.luau        bootstrap: requires every module in Systems/, calls init() on all, then start()
  Systems/                one ModuleScript per system (Currency, Generators, Upgrades, Rebirth, Data, ...)
src/client/               -> StarterPlayerScripts.Client
  init.client.luau        same two-phase bootstrap for Controllers/
  Controllers/            one ModuleScript per UI/feature controller
assets/                   textures/, icons/, models/ - source art, not synced by Rojo
tests/                    Lune unit tests for pure shared modules
scripts/check.ps1         runs every check below in one go
```

## Commands

Tool versions are pinned in `rokit.toml`; run `rokit install` once on a new machine.

- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check.ps1` — **run before finishing
  every task**: strict type check + lint + format check. Add `-Fix` to auto-format first.
  The same checks run in GitHub CI on every push.
- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/studio-test.ps1` — build the code
  into `build/EssenceIncremental.rbxlx` and open it in a new Studio window for play-testing
- `rojo serve` — live-sync `src/` into Studio (Rojo plugin must be connected)
- `rojo build -o build.rbxl` — build a place file (never commit it)
- `selene src` — lint; must pass before committing
- `stylua src` — format; `stylua --check src` must pass before committing
- `lune run <script>` — run plain Luau outside Studio (unit tests for pure math modules)
- `wally install` — install packages into `Packages/` (git-ignored)

## Skills

Codex and Claude both have the Roblox skills: setup, new-system, review, architecture,
security, datastores, ui, performance, testing, luau-strict-typing. In Codex they are named
`$roblox-setup`, `$roblox-new-system`, `$roblox-review`, `$roblox-security`, and so on. Use the
matching skill before writing that kind of code.

## Code rules

- Every `.luau` file starts with `--!strict`. Fix type errors; do not silence them with `any`.
- ModuleScripts only. No `_G`, no `shared`, no loose Scripts inside Workspace parts.
- Systems and controllers expose `init()` (wire up, no yielding) and `start()` (begin loops;
  runs in its own thread). No cross-system
  `require` cycles; talk through the system's public functions or Signals.
- One file per system or controller. Keep files under ~400 lines; split when they grow.
- Clean up every connection (store it, disconnect on PlayerRemoving / Destroy).
- No allocations in `RunService` per-frame callbacks; income ticks run on the server at a
  fixed interval (for example 1 s), not every frame.

## Incremental-game rules (the important part)

- **Server is the only source of truth for money.** The client never sends amounts, prices or
  results. A purchase remote sends only *what* to buy (an id); the server looks up the price in
  Config, checks the balance, deducts, grants, and replicates the new state.
- Validate every remote argument's type and range, and rate-limit every remote per player.
- **Big numbers:** values pass 1e308 in late game. Store currency through the shared `BigNum`
  module (mantissa + exponent), never a raw `number`, once values can exceed ~1e15.
  All formatting goes through `Util/NumberFormat` (1.23K, 4.56M, ... then 1.23e45).
- **Balance lives in `src/shared/Config`**: base costs, growth rates (cost = base * growth^owned),
  production rates, rebirth thresholds and multipliers. Never hard-code a number in a system.
- **Offline earnings** are computed on the server at join from the saved timestamp
  (`os.time()`), capped (for example 8 hours) and multiplied by the offline rate in Config.
- **Rebirth** resets an explicit list of fields and keeps an explicit list; both lists live in
  Config so nothing is reset or kept by accident.
- **Saving:** DataStore through one Data system only, with session locking, retry with backoff,
  autosave every ~60 s, save on PlayerRemoving and in `game:BindToClose`. Every profile has a
  `schemaVersion`; add a migration whenever the shape changes. Never wipe data on a load error:
  kick the player instead.
- Leaderstats and UI show *replicated* values; they are never read back as truth.
- Dev products and game passes are granted only in `MarketplaceService.ProcessReceipt`, which
  must be idempotent (record the PurchaseId before returning PurchaseGranted).

## UI

- Scale-based sizing with `UIAspectRatioConstraint`; test at phone and desktop sizes.
- Numbers tween up instead of jumping; purchase buttons give instant feedback (sound + scale pop)
  but the real result comes from the server.

## VFX, art and effects

Only the **vfx/art agent** (Codex agent 5, or Claude) drives Blender and Roblox Studio; code agents
never touch them, so two agents never fight over the same app.

- **Effects are code.** Every particle burst, trail, beam, glow and screen effect lives in
  `src/shared/Effects/<Name>.luau` as a function that builds the instances with explicit property
  values (ParticleEmitter, Beam, Trail, Highlight, UIGradient, etc.). Tune them live in Studio
  (`execute_luau`, playtest, `screen_capture`), then write the final values back into the file.
  Nothing that only exists inside Studio counts as done.
- **UI motion is code** in the client controllers: TweenService, number count-ups, button pops,
  floating "+$" text, coin fly-to-counter, shine sweeps. Respect the roblox-ui skill.
- **Textures and icons** (generated with the imagegen skill or rendered in Blender) are saved as
  PNG under `assets/textures/` or `assets/icons/`. **Models** from Blender are exported as FBX to
  `assets/models/` with the `.blend` source next to them.
- **Never upload to Roblox yourself** and never use paid generators (Blender generate_3d,
  generate_image, generate_video). List anything that needs uploading in your final message; the
  user approves and uploads it, and the resulting asset ids go in `src/shared/Config/Assets.luau`.
- Keep effects cheap: particle Rate/Lifetime as low as looks right, effects destroyed when done,
  and a global "reduced effects" setting that halves or disables them.

## Roblox gotchas found in playtests

- Setting `TextWrapped = false` on a label resets `TextScaled` to false. Set `TextScaled = true`
  again afterwards (or set TextWrapped first).
- `SurfaceGui.MaxDistance` is measured from the character, not the camera; spawn is ~100 studs
  from the Pale Hollow boards, so keep it >= 300.
- Never parent non-Model helpers (folders) inside a folder that code iterates expecting Models
  (e.g. `Workspace.LocalEssences` holds an `EssenceGroundGlows` folder) — filter with `IsA`.

## Testing

- Pure math (cost curves, BigNum, offline earnings, rebirth multipliers) lives in shared modules
  with no Roblox services, so it can be unit-tested.
- Debug/cheat remotes (give money, skip time) exist only behind a `RunService:IsStudio()` check
  plus an allow-list of user ids, and are never reachable in a live server.
- In a Studio playtest, type `/devhelp` in chat for the dev chat commands (`/rich`, `/x 10000`,
  `/give essence 1e15`, `/asc 10`, `/unlockall`, `/tp <zone>`, ...). They live in
  `Systems/DevChat.luau`; the allow-list is `Config.DEV_USER_IDS`.

## Working with several agents at once

- Each agent owns the files of its task. Do not edit files outside your task; if you need a
  change elsewhere, say so in your final message instead.
- Shared files (`Types.luau`, `Config/`) change in small additive edits only.
- End every task with: files changed, what was verified (selene/stylua/Studio playtest), and
  anything left undone.

## Git

- Never commit `*.rbxl`, `*.rbxlx`, `Packages/`, `sourcemap.json` or secrets (Open Cloud API keys).
- Small commits with plain messages ("Add generator purchase system").
