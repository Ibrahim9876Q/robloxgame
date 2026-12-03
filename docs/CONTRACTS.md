# Contracts between systems

Five agents build in parallel. These contracts are how their code fits together without
waiting for each other. **Code against these exact names and shapes.** If a contract is wrong
or missing something, say so in your final message instead of inventing a different one.

Already written by the lead (read-only for agents unless told otherwise):
`src/shared/Types.luau`, `src/shared/Net.luau`, `src/shared/Util/BigNum.luau`,
`src/shared/Util/Signal.luau`, `src/shared/Config/*`, `src/client/Controllers/StateController.luau`.

## File ownership (phase 1)

| Agent | Owns (create/edit only these) |
|---|---|
| 1 — economy core | `src/shared/Stats.luau`, `src/shared/Formulas.luau`, `src/server/Systems/DataService.luau`, `src/server/Systems/StateService.luau`, `src/server/Systems/EconomyService.luau`, `tests/Formulas.spec.luau`, `tests/Stats.spec.luau` |
| 2 — gameplay loops | `src/server/Systems/EssenceService.luau`, `src/server/Systems/RuneService.luau`, `src/server/Systems/EnergyService.luau`, `src/server/Systems/TitleService.luau`, `src/client/Controllers/EssenceController.luau`, `src/client/Controllers/GateController.luau`, `src/client/Controllers/CharacterController.luau` |
| 3 — world / map | `src/server/Systems/WorldBuilder.luau`, `src/server/World/**`, `src/client/Controllers/AtmosphereController.luau` |
| 4 — GUI | `src/client/Controllers/HudController.luau`, `src/client/Controllers/MenuController.luau`, `src/client/Controllers/BoardsController.luau`, `src/client/Controllers/NotifyController.luau`, `src/client/UI/**` |
| 5 — VFX | `src/shared/Effects/**`, `src/client/Controllers/AuraController.luau`, `src/client/Controllers/WorldFxController.luau` |

Bootstraps (`init.server.luau`, `init.client.luau`) require every ModuleScript in
`Systems/` / `Controllers/`, call every `init()` (no yielding), then every `start()` in its
own thread. Order between modules is **not** defined: never rely on another system's `start()`
having run; do cross-system lookups in `start()`, not at require time, unless you only
require shared modules.

## Server APIs

### StateService (agent 1) — the only place player data is mutated

```lua
StateService.get(player: Player): Types.PlayerData?            -- nil until loaded
StateService.getStats(player: Player): Types.DerivedStats?     -- cached, recomputed on change
StateService.mutate(player: Player, fn: (data: Types.PlayerData) -> ()) -- runs fn, marks dirty, recomputes stats
StateService.addCurrency(player: Player, currency: Types.CurrencyId, amount: Types.BigNum)
                                                                -- adds (amount may be negative); essence also adds to
                                                                -- essenceThisAscension and essenceLifetime when positive
StateService.canAfford(player: Player, currency: Types.CurrencyId, amount: Types.BigNum): boolean
StateService.loaded: Signal<Player>                              -- data ready (fires once per player)
StateService.removing: Signal<Player>                            -- before data is released on leave
StateService.statsChanged: Signal<Player, Types.DerivedStats>
StateService.progressReset: Signal<Player, "ascend" | "transcend">  -- fired by EconomyService after a reset
```

StateService also mirrors `data.equippedTitle` to `Player:GetAttribute("Title")` and the essence
tier to `Player:GetAttribute("EssenceTier")` after every change, and keeps `leaderstats`
(`Essence` as a formatted StringValue, `Ascensions` IntValue).

Replication: StateService sends `StateSnapshot` (a `Types.ClientState`) to the player at most
every 0.2 s while dirty, plus immediately on `RequestSnapshot`.

### Stats / Formulas (agent 1, shared, pure — usable on client too)

```lua
Stats.compute(data: Types.PlayerData): Types.DerivedStats
Formulas.upgradeCost(def: Types.UpgradeDef, level: number): Types.BigNum
Formulas.maxAffordable(def: Types.UpgradeDef, level: number, budget: Types.BigNum): (number, Types.BigNum) -- levels, total cost
Formulas.shardGain(data, stats-in-progress?) / Formulas.aetherGain(...)  -- agent 1 decides exact signatures
Formulas.essenceTier(ascensions: number): number
Formulas.runeBoost(def: Types.RuneDef, count: number): number
Formulas.rollTitle(luck: number, rng: Random): string            -- title id, rarest checked first
Formulas.rollRune(luck: number, rng: Random): string             -- rune id, rarest checked first
```

Luck rule (runes and titles): iterate rarest to commonest; each entry hits with probability
`min(1, luck / chance)`; if none hit, return the commonest.

### EconomyService (agent 1)
Handles `BuyUpgrade`, `Ascend`, `Transcend`, `UnlockZone`, auto-ascend, offline earnings
notification. Sends `UpgradeBought`, `Ascended`, `Transcended`, `ZoneUnlocked`, `Notify`.

### Gameplay services (agent 2)
Listen to `StateService.progressReset` to clear a player's essences (send `EssenceRemoved`).
EssenceService also applies `stats.walkSpeed` to the player's Humanoid on spawn and on
`statsChanged`. Every reward checks the relevant zone is unlocked server-side (a client that
walks through a barrier gets nothing).

## Remote payloads (Net.luau names)

Server → client:
- `StateSnapshot(state: ClientState)`
- `EssenceSpawned(list: { EssenceSpawn })` — new essences for this player only
- `EssenceRemoved(ids: { number })` — server removed them (ascend, field change)
- `EssenceCollected(ids: { number }, gained: BigNum)` — confirmed collects + total value
- `Notify(payload: { text: string, kind: "info" | "success" | "error" | "rare", color: Color3? })`
- `TitleRolled(payload: { titleId: string, isNew: boolean, auto: boolean })`
- `RunesOpened(counts: { [runeId]: number })` — batched about once per second
- `Ascended(payload: { ascensions: number, tier: number, shards: BigNum })`
- `Transcended(payload: { transcendences: number, aether: BigNum })`
- `ZoneUnlocked(zoneId: string)`
- `UpgradeBought(payload: { id: string, levels: number, newLevel: number })`

Client → server (server validates every argument's type and range, rate-limits each player):
- `CollectEssence(ids: { number })` — at most 200 ids per call
- `BuyUpgrade(upgradeId: string, amount: "one" | "max")`
- `Ascend()`, `Transcend()`
- `UnlockZone(zoneId: string)`
- `RollTitle()` — manual roll (auto-roll runs server-side when settings.autoRoll is true)
- `EquipTitle(titleId: string?)` — nil unequips
- `SetSetting(key: string, value: boolean)` — keys: autoRoll, reducedEffects, hideOtherAuras, autoAscend
- `RequestSnapshot()`

**Combo (phase 3):** EssenceService tracks each player's collect combo server-side (Config
COMBO_*): every confirmed pickup within COMBO_TIMEOUT of the previous adds to it, otherwise it
resets; the combo multiplier scales essence gained. It is mirrored as player attributes
`Combo` (number) and `ComboRank` (string from Config.COMBO_RANKS) for the HUD.

**Collection bonuses (phase 3):** Stats.compute multiplies essence by
`(1 + TITLE_INDEX_BONUS)^uniqueTitlesOwned * (1 + RUNE_INDEX_BONUS)^uniqueRunesDiscovered`
and reports them in `multipliers` under the StatIds `titleIndex` and `runeIndex`.

The equipped title is also mirrored to the player as attribute `Player:GetAttribute("Title")`
(string or nil) so every client can render everyone's aura. The essence tier is mirrored as
`Player:GetAttribute("EssenceTier")` (number).

## World anchors (agent 3 builds, everyone else finds by path)

WorldBuilder builds everything in its `init()` under `Workspace.World`. Other systems look the
anchors up in `start()` with `WaitForChild`.

```
Workspace.World
  Spawn                       SpawnLocation (in the Pale Hollow)
  Fields/<fieldId>            invisible anchored Part, top face = spawn surface; size = field area
                              (pale_field, twilight_field, astral_field), attribute FieldId
  Boards/<boardId>            anchored Part (~14 x 9 x 1), Front face shows the board
                              ids: EssenceUpgrades, AscensionUpgrades, Ascend, RuneUpgrades,
                              RuneIndex, EnergyUpgrades, Titles, TranscendUpgrades, Transcend
  Gates/<zoneId>              Model: "Barrier" Part (CanCollide true, blocks the path),
                              "Sign" Part (cost sign anchor, Front face), attribute ZoneId
  Pads/RuneAltar              invisible cylinder Part marking the rune circle (stand inside)
  Pads/EnergyPad              invisible cylinder Part marking the energy pad
  Pads/TitleShrine            Part at the shrine centre (aura display / roll VFX anchor)
  Zones/<zoneId>              invisible, CanCollide false, CanQuery false region Parts
                              covering each zone (used for "which zone am I in")
```

All anchor Parts: `Anchored = true`, invisible anchors have `Transparency = 1`,
`CanCollide = false`, `CanTouch = false`, `CanQuery = false` (except Barriers, which collide).

## Effects API (agent 5, `src/shared/Effects/`)

```lua
Effects.Essence.create(tier: number): Model     -- teardrop essence flame, PrimaryPart set,
                                                -- anchored, no collision/query/touch; caller parents & positions
Effects.Essence.setDetail(model: Model, level: "high" | "low")   -- low = fewer/no emitters (far/reduced effects)
Effects.Essence.collect(model: Model, target: BasePart?)          -- flies to target / bursts, then destroys model
Effects.Aura.apply(character: Model, titleId: string): () -> ()   -- returns cleanup function
Effects.Burst.ascend(character: Model, tier: number)              -- world burst at the player
Effects.Burst.transcend(character: Model)
Effects.Burst.unlock(position: Vector3, color: Color3)            -- gate opening
Effects.Screen.flash(color: Color3, intensity: number)            -- client full-screen flash
Effects.Screen.rareRoll(titleId: string)                          -- cinematic for rare titles
Effects.Ring.collectRange(character: Model, radius: number): (radius: number) -> ()  -- ground ring; returns setter
```

`Effects` is `src/shared/Effects/init.luau` returning `{ Essence = ..., Aura = ..., Burst = ...,
Screen = ..., Ring = ... }`. Client-only functions must no-op or error clearly on the server.

## GUI (agent 4)
Reads `StateController.get()` / `.changed`, fires remotes via `Net.event(...)`. In-world boards
are `SurfaceGui`s created in `PlayerGui` with `Adornee = Workspace.World.Boards.<id>` (and gate
signs) so buttons are clickable. Uses `Effects.Screen` for flashes and `BigNum.format` for every
number.
