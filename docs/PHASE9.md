# Phase 9 — Floors, rune altars, clarity, quality and performance

The user played phase 8 and asked for a big pass. Their words, summarised:
- "Everything should be optimized more because it's really laggy."
- Several rune altars (4-5). The first one is free with no essence requirement.
- A teleport UI for every island.
- The map becomes **floors**: the main island, then a higher **second floor** with its
  islands, then a **third floor**, each matching what unlocks it (ascensions, transcendences).
- **Clarity**: boards next to every mechanic explaining what it is and what the levels mean
  (titles: what each rarity gives; runes: what luck/bulk/speed do...).
- **Ascension scaling**: the first ascension is easy, then it gets much harder (exponential).
- **No barriers or map borders.** The player can walk anywhere. Instead, the thing you interact
  with shows its requirement: a tree pedestal says "Requires X" instead of buying, a rune altar
  shows the requirement instead of chances/runes until it is met, then it unlocks.
- Much higher quality auras, animations and models ("right now they are low poly and don't fit").
- Publish to Roblox (the lead does that with the user).

References are in `build/refs/phase9/` (local, not committed):

| File | What it shows |
|---|---|
| `capture-01..13.png` | Frames from the user's capture of another incremental game they like. The look we're aiming for: dense, polished, glowing, bold, readable. |
| `01-rarities-board-ref.webp` | A "Current → Next" rarity board above a roll pad: current rarity, its stats, the next one, its stats. |
| `03-rune-altar-quality-ref.png` | Rune altar quality bar: carved pillars with runes, green flame braziers, a big crystal on a pedestal, a glowing circle. |
| `04-portal-quality-ref.webp` | Portal quality bar: a framed ring portal with stairs, swirling vortex, coloured light. |
| `05-hud-style-ref.webp` | HUD style: currency stack, big square menu buttons, progress text at the top. |
| `02-our-gate-remove-barrier.webp` | Our gate. Remove the barrier; keep an info panel. |
| `aura-tutorial-01..10.png` | Frames from two TerKungTH aura tutorials the user linked (techniques below). |

**Originality rule:** the user wants the UI and runes to work and feel like the game in their
capture. Build the same *mechanics* and the same level of polish and juice, but in our own
art: our own colours, icons, names, layouts and wording, in the Essence Incremental space
theme. Do not copy that game's exact UI art, layouts, names or text. Do not try to identify or
fetch assets from it.

## 1. Three floors (agent 3 builds, everyone uses the zone ids)

`ZoneDef.floor` is new. Floors are vertically stacked, each a big platform plus its islands,
joined by **lift beams** (a glowing column you step into that carries you up/down in ~2 s) and
the teleport menu. There are **no barriers anywhere**: every floor and island is reachable on
foot and by lift.

| Floor | Height | Zones |
|---|---|---|
| 1 Ground | y≈0 | pale_hollow (spawn, Pale Field, Ascend), rune_sanctum (**Starter** + **Advanced** altars, now free to enter), aura_shrine (title roll pad + rarity board) |
| 2 Ascension floor | y≈+220 | storm_spire, starfall_isle (**Prime** altar + Galaxy), twilight_field, lunar_crater, comet_reach, rift (Transcend) |
| 3 Transcendence floor | y≈+440 | astral_field (**Ancient** altar), solar_array, nebula_drift, void_singularity, constellation_peak (**Celestial** altar) |

Each floor has an arrival plaza with a floor sign ("FLOOR 2 · ASCENSION TERRACE"), a big
directory board listing its zones with each one's requirement, and lift beams down and up.

## 2. Requirements at the point of interaction (no gates)

Remove every Barrier. Zone unlocks still happen on the server (ProgressService), and every
reward is still server-gated. A locked thing shows **why** right where you use it:
- Tree tiles of a locked island: the tile shows the requirement ("Requires 5 Ascensions") in
  place of the cost, plus a lock icon. Pressing E shows a toast with the requirement.
- Rune altars: the panel shows the requirement and progress in place of the chances/RPS until
  met. The circle is dim, then an unlock burst plays.
- Activity pads (galaxy feed, mining, comets, solar, void, constellation): a floating panel with
  the requirement + progress when locked.
- The old gate sign becomes a free-standing info panel at the island entrance (name, one-line
  description, requirement, progress). It never blocks.

## 3. Rune altars (agents 1, 2, 4, 5)

Five altars (`Config.RuneAltars`): Starter (free, floor 1), Advanced (1 Ascension, floor 1),
Prime (5 Ascensions, floor 2), Ancient (1 Transcendence, floor 3), Celestial (3 Transcendences,
floor 3). How they work:
- Each altar has its **own pool** of 6-10 runes (`RuneDef.altar`), rarest checked first with luck.
- Stand in an altar's circle to open its runes automatically. RPS = runeBulk / runeInterval.
- Each rune has 1-4 **boosts** with a **cap** ("x11 Blocks [MAX]" style: our version shows
  "x11 Essence [MAX]" once capped). The boost grows with sqrt(count).
- Each altar has its own **milestones** by runes opened there (x1.25 Rune Bulk, x1.1 Rune
  Luck, "Unlocks a hidden rune", +rune bulk...).
- The world panel above/beside an altar (agent 4) shows, on the left: RPS, rune luck, rune
  bulk, rune speed, opened count, time spent opening here, "x / N discovered". On the right:
  the next milestones with their requirement ("100 opens"). If the altar is locked, it shows only
  the requirement and progress.
- A rolling feed in the bottom-right lists recent gains by rarity ("+24.9B Common", "+460 Rare"),
  colour-coded, batched once a second.
- The Runes menu has one **tab per altar** with rune cards: name, rarity label, count owned,
  every boost (with [MAX] when capped) and its chance ("95%", "1/2.86K"). Undiscovered runes
  show "???" and their chance. A locked altar's tab shows its requirement.

## 4. Titles: roll pad + rarity board (agents 1, 2, 4)

Stand on the roll pad in the Aura Shrine to roll titles (no button needed; auto-roll keeps
working). Above the pad, a big **"RARITIES"** board shows **CURRENT** (your best title: name,
rank #, 1-in-N chance, its essence multiplier and other bonuses) → **NEXT** (the next rarer
title and what it would give). Below it: your luck, roll speed and bulk. Beside it, an
explanation board lists every rarity tier and what it gives. `data.bestTitleRank` tracks the
highest rank reached.

## 5. Ascension scaling (agent 1)

The first ascension is quick (~3-5 minutes of play). After that the requirement grows
exponentially and super-exponentially, so each one is a real goal (~2x the previous time in
the early game, much more later). Shards and multipliers are re-tuned so the floors unlock at
sensible times. Re-run and extend `tests/sim` and report the timeline: minutes to ascension 1,
2, 3, 5, 10 and to transcendence 1, 2, 3.

## 6. Clarity boards (agents 3 place, 4 render)

Next to every mechanic there is a large, readable explanation board (title + 4-8 short bullet
lines, coloured keywords): Essence & the field, Upgrades, Ascension (what it resets, what you
get), each Rune altar (what runes are, luck/bulk/speed/clone), Titles & rarities, Classes &
auras, the Galaxy, each island activity, the Teleport menu, Transcendence. Board anchors:
`Workspace.World.InfoBoards/<id>`, with the text from `src/client/UI/InfoText.luau` (agent 4).

## 7. Teleport menu (agents 1/2 server, 4 UI)

A "Teleport" menu button opens a list of every zone grouped by floor, with its icon, accent
colour, requirement (shown but never blocking) and a Go button. Remote `Teleport(zoneId)`:
the server validates the id, rate-limits (1 per 2 s), and pivots the character to
`Workspace.World.Spawns/<zoneId>` (agent 3 adds one spawn point per zone, facing its main
attraction). A short screen fade plays on the client.

## 8. Quality: models, VFX, animations (agents 5, 3)

- **Model kit (agent 5):** build high-quality models for the world, saved as `.rbxm` files in
  `models/` (synced to `ServerStorage.Models`). Sources, in order of preference: models agent 5
  builds in Studio with detailed parts/unions and MeshParts; free **Creator Store** models and
  meshes found with the Studio MCP `search_asset` / `insert_asset` tools (keep only geometry,
  textures and lights; **delete every Script, LocalScript and ModuleScript** inside them; check
  the creator and the license); Roblox Studio's own `generate_mesh` / `generate_material`.
  Never use paid Blender generators; never upload anything yourself. Kit list (minimum): rune
  altar (pillars with carved glowing glyphs, braziers, crystal on a pedestal, circle base), roll
  pad, ring portal / lift beam frame, lanterns, crystal clusters, trees (bare white crystal trees
  and lush ones), rocks/cliffs, ruins and arches, benches/fences/railings, banners, floating
  rock islands' undersides, board frames. Document each in `models/README.md`.
- **World (agent 3):** use the kit (`ServerStorage.Models`) through a `ModelKit` helper that
  falls back to the current part-built props if a model is missing, so the map works at every
  step.
- **Auras (agent 5):** rebuild the class auras and the top title auras with the techniques from
  the two tutorials (see `aura-tutorial-*.png`). Layered emitters on the HumanoidRootPart and
  torso; body aura `EmissionDirection` Top, `Lifetime` 0.4-1.0, `Rate` 15-30, `Rotation`
  -360..360, `RotSpeed` -500..500, `Speed` 2.5-3.5, `SpreadAngle` 90-360, Shape volume outward.
  Lightning flipbooks (4x4 / 8x8) with very short lifetimes (0.05-0.15), two sizes (1.5 and
  1-0.75), `Rate` 10-20. Ground circles: flat orientation, `Transparency` 0.75-0.95, `Rate` 5-15,
  `Speed` 1-4, high LightEmission. Squash for streaks. Smoke and aura glow with `Lifetime` 1.5+
  and random rotation, at a rate low enough not to spam. Real flipbook and soft-glow textures:
  find free Creator Store image assets by id (search with `search_asset`, record ids and
  creators in `src/shared/Effects/Textures.luau`).
- **Animations:** idle/walk polish is not needed; the "animations" are VFX and UI motion. UI
  motion stays in agent 4's code.

## 9. Performance budget (everyone)

Measured on the lead's machine in a fresh playtest: 13,700 parts, 188 lights on, 696 beams on,
365 particles/s, 9,800 PlayerGui descendants, 3.2 GB memory, 86k instances. The user's game
lags. Targets, measured standing at spawn and on each floor:
- **Parts** ≤ 6,000 in the world (merge decor, use fewer bigger parts and meshes; floors other
  than the player's can be stripped to a cheap far version on the client, see below).
- **Lights**: ≤ 40 enabled, none with shadows except ≤ 4 hero lights. Use emissive Neon,
  SurfaceGui glows and Beams instead.
- **Beams** ≤ 150 enabled near the player; **particles** ≤ 250/s near the player.
- **PlayerGui** ≤ 3,000 descendants: in-world SurfaceGuis are only created/enabled within
  ~120 studs of the player and destroyed beyond ~180.
- **Memory** ≤ 1.5 GB in Studio playtest.
- Decor parts: `CanCollide`, `CanQuery`, `CanTouch` false, `CastShadow` false.
- One shared client scheduler for animated effects (no per-effect RenderStepped connections),
  with distance culling and 30 Hz updates for anything more than 60 studs away.
- **Floor culling (agent 5 owns the client part):** effects and animated parts on floors the
  player is not on are paused/disabled.
Agent 5 measures before/after with the same counts plus the MicroProfiler (Studio MCP
`rbx-perf-profiling` skill) and reports the numbers.

## File ownership (phase 9)

Same owners as phase 8 plus:

| Agent | New or changed files |
|---|---|
| 1 economy (xhigh) | Formulas/Stats (ascension curve, rune boosts with caps, altar stats, title rank), DataService/ProfileSchema schema 2→3 migration (`runeAltars`, `bestTitleRank`), ProgressService (altar unlocks, ranks), **new** `Systems/TeleportService.luau`, `Config/{Runes,RuneMilestones,Upgrades,Space,Trees}.luau` balance, `init.luau` numbers (ASCEND_*), `tests/**` |
| 2 gameplay | `RuneService` (5 altars, per-altar pools/milestones/feed), `TitleService` (roll pad), every activity service (requirements without barriers), `GateController` → `RequirementController` (info panels' server-driven state, no barriers), `CharacterController` (lift beams) |
| 3 world | `World/**`, `WorldBuilder`, `AtmosphereController`: the 3 floors, lifts, spawns, info-board anchors, ModelKit placement, part/light budget |
| 4 GUI | HUD/menus/boards: Runes tabs, altar world panels, rarity board, info boards + `UI/InfoText.luau`, Teleport menu, requirement panels on tiles/altars/pads, rune gain feed, PlayerGui budget |
| 5 VFX/art | `models/**` (the kit), `Effects/**`, `AuraController`, `WorldFxController`: auras, altar/portal/lift VFX, the client scheduler + floor culling, performance measurements |

Lead-owned: `Types.luau`, `Net.luau`, `Config/{init (structure),Currencies,Zones,Classes,RuneAltars}.luau`, `default.project.json`.
New contracts already added by the lead: `RuneAltarDef`, `RuneBoost`, `RuneDef.altar/boosts`,
`RuneMilestoneDef` per altar, `PlayerData.runeAltars/bestTitleRank`, `ZoneDef.floor`,
Net `Teleport`, `Config.RuneAltars`, `ServerStorage.Models` ← `models/`.
`RunesOpened` payload becomes `{ altar: RuneAltarId, counts: { [runeId]: number } }`.

New world anchors (agent 3): `Workspace.World.RuneAltars/<altarId>` (Part at the circle
centre; stand within its radius, attribute `Radius`), `Pads/TitleRoll`, `Boards/Rarities`,
`InfoBoards/<id>`, `Spawns/<zoneId>`, `Lifts/<name>` (attributes `From`, `To` floor numbers).
`Pads/RuneAltar` is replaced by `RuneAltars/*`; `Gates/<zoneId>` keep only `Sign` (no Barrier).

## Done means
`scripts/check.ps1` passes; the budgets above are met and reported; every floor, altar, the
teleport menu, the rarity board and the info boards work in a Studio playtest; screenshots from
~18 studs behind the player of each altar, each floor, the HUD, the Runes menu, the Teleport
menu and every class aura at max power.
