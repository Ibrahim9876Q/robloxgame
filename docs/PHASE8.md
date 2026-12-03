# Phase 8 — Cosmos expansion

The user's verdict on phase 7: the world feels static ("no actual VFX or glowing things or
animations"), the UI needs to be "a lot better", gates should not cost currency, the map is too
small and dark, and the game needs a second layer of progression. This phase fixes all of it.
Reference images and frames from the user's videos are in `build/refs/phase8/` (local only, not
committed). Look at them before you start.

| File | What the user said |
|---|---|
| `01-ring-on-stairs.png` | The collect ring lags behind and stays flat on stairs/slopes. It must follow smoothly and tilt to the floor so it always looks like a circle on the ground |
| `02-hub-needs-vfx.webp` | Spawn hub: add real animations and effects everywhere. Today it is static boards and lamps |
| `03-gate.png`, `05-aura-shrine-gate.png` | No currency gates: show "Unlocks after X" UI, unlock at a progression milestone |
| `04-island-overview.webp` | Far more effects around the island, in **Sol's RNG style** (`06-solsrng-style-vfx-sheet.webp`). Brighter game, bigger map |
| `07-upgrade-tree-reference.webp` | Upgrade trees laid out as glowing tiles on the ground, linked by light lines, with a centrepiece you feed. Use the idea, tailored to our dark space theme, with better UI/VFX |
| `08-golden-aura-reference.webp` + `video-*.png` | Aura styles: Demon Aura, Megumin Explosion, Chromatic Opus, Celestial Rain, golden circle |

## 1. Progression milestones replace currency gates

`ZoneDef.cost/currency/ascensionsRequired` are gone. Every zone (and class) has
`requirement: UnlockRequirement` (`kind` = free | lifetimeEssence | ascensions | transcendences |
galaxyLevel | treeNodes, `amount`, `label`). The **server unlocks automatically** the moment a
requirement is met (checked after every state change and on join), then sends `ZoneUnlocked` +
a "rare" Notify. The barrier dissolves with `Effects.Burst.unlock`. Gate signs show the zone
name, its one-line description, the requirement label and a live progress bar ("2 / 5
Ascensions"). There is no unlock button any more. `UnlockZone` remote is deprecated (remove the
handler; the name stays in Net until phase 9).

## 2. Bigger, brighter map with 7 space islands

The main island stays in the middle. The world is spread out more (roads wider, zones further
apart) and **seven floating islands** ring it at different heights. Each one is joined by a glowing
light bridge (a translucent neon walkway with flowing light) or a launch pad (a ring you step into
that flings you along a beam). Each island has its own palette and landmark, a tree plaza
(`Trees/<treeId>`), its activity anchors and a gate at the bridge end.

| Zone id | Island | Activity → currency | Tree | Landmark |
|---|---|---|---|---|
| starfall_isle | Starfall Isle | stars fall on the star field, collected like essence → **Stardust**. Feed it into the **Galaxy Core** (stand on the feed ring) to level the galaxy; at max level it **Evolves** (Dust Cloud → Protostar Nebula → Spiral Galaxy → Quasar Heart → Cosmic Web) for **Quasar Cores** | galaxy (costs Essence **and** Stardust; the big essence multipliers: this is the "second tier item") | giant rotating galaxy centrepiece |
| lunar_crater | Lunar Crater | mine moon-rock nodes (stand in range: auto hits every mineInterval) → **Moonstone** | lunar | cratered grey moon surface, earthrise in the sky |
| nebula_drift | Nebula Drift | nebula wisps drift across the field; stand in siphonRange to drain them → **Nebula Gas** | nebula | pink/violet gas clouds, floating crystal shards |
| comet_reach | Comet Reach | a comet is announced, streaks in and crashes at a landing site; reach it in time → **Comet Shards** (any player can claim their own copy) | comet | icy cliffs, comet tails in the sky |
| solar_array | Solar Array | stand in the focused sunbeam (mirror array rotates around it) → **Solar Flux** | solar | huge sun disc low in the sky, gold mirrors |
| void_singularity | Void Singularity | feed 10/50/100% of a currency into the black hole → **Void Matter** (log curve) | void | black hole with accretion disc, debris spiralling in |
| constellation_peak | Constellation Peak | stand on lit star pads in the shown order to trace a constellation → **Starlight** | constellation | observatory dome, star map on the floor |

`starlight` and `quasarCores` are also spent in the late galaxy-tree nodes.

## 3. Upgrade trees (physical, like the reference)

`Config.Trees` lists every node (`TreeNodeDef`): grid position, parents, **one or more costs
paid together**, max level, effect (same `UpgradeEffect` as upgrades), optional `galaxyStage`.
Tiles are laid out on `Workspace.World.Trees/<treeId>` at
`anchor.CFrame * CFrame.new(grid.X * TREE_TILE_SPACING.X, top, -grid.Y * TREE_TILE_SPACING.Y)`
(row 0 nearest the entrance, rows go into the plaza). Each tile is a slab with a SurfaceGui:
name, level `x / max`, effect line, every cost with its icon, state colours (locked = dim with
padlock, buyable = pulsing outline, maxed = gold "MAXED", owned 1+ = accent). Animated light
links run between parent and child tiles. Buy by walking onto a tile and pressing E/clicking it
(`BuyTreeNode(id, "one")`, hold or shift for max). Locked children of unowned parents show `???`.

## 4. Classes = aura style, essence = aura colour and size

Every player always has a **class aura**. `Config.Classes` (Wanderer, Demon, Arcanist,
Celestial, Prism, Solar, Abyssal) unlock by milestone and are picked in the new Classes menu
(`SelectClass(id)`). Each gives a small passive bonus. The **style** comes from the class
(`styleNotes`, from the user's videos). The **colour** follows the essence tier. The **size**
follows `stats.auraPower` (log of current essence): it grows live as essence goes up and shrinks
after an Ascension. Replicated as Player attributes `Class` (string) and `AuraPower` (number,
updated at most once a second, rounded to 0.01). An equipped **title** aura still shows. While a
title is equipped, the class aura drops to its ground + body layers so the two don't pile up.

## 5. Sol's-RNG-style VFX everywhere

Look at `06-solsrng-style-vfx-sheet.webp`: bold, saturated, glowing shapes with dark outlines.
Crackling lightning orbs, fireballs and comets with long trails, black-hole orbs, explosive
bursts, electric domes. Use that energy for:
- ambient world VFX around every island and the main island (comets crossing the sky, orbiting
  lightning orbs over landmarks, meteor fireballs falling into the void below, black-hole orbs,
  energy domes on activity sites, magic circles under boards);
- the hub (`02-hub-needs-vfx.webp`): board frames with light running around them, shine sweeps,
  floating motes, lanterns that flicker and pulse, flowing light along the field border, a
  beacon on the Ascend altar, things that move;
- every activity event (star land/collect, mining hits and rock breaks, comet incoming/impact,
  galaxy feed stream/level up/evolve cinematic, void feed, constellation complete).
Everything respects Reduced Effects and the distance LOD.

## 6. Brighter, better UI

The world is about 25% brighter (keep night sky and auroras, but lift ambient, exposure and fog
colour so everything reads). The UI gets a full pass: one design system (Theme) with dark glass
panels, neon accent strokes and gradients, real drawn icons (no letter glyphs), drop shadows,
consistent type scale, and motion everywhere (menus slide and stagger in, buttons
hover-scale/press-pop, shine sweeps, numbers count up, progress bars glow). The currency column
shows Essence plus the currencies of the zone you are in, with an expandable "all currencies"
drawer. A zone banner slides in when you enter a zone. New menus: Classes and Galaxy. New
in-world boards: `Boards/Galaxy` (stage, level, xp bar, Feed/Evolve buttons), `Boards/VoidFeed`
(pick currency + 10/50/100%), `Boards/Classes` (near spawn, opens the Classes menu).

## 7. Collect ring

The ring follows the character every rendered frame (no 0.1 s ground step and no snap). It is
placed from a small fan of downward raycasts (centre + 4 at the radius) fitted to a plane, so it
tilts to stairs and ramps and never clips into a step or floats in the air. Position and tilt are
smoothed (critically damped). It fades out mid-air while jumping or falling.

## File ownership (phase 8)

| Agent | Owns (create/edit only these) |
|---|---|
| 1 economy (xhigh) | `src/shared/Stats.luau`, `src/shared/Formulas.luau`, `src/server/Systems/{DataService,StateService,EconomyService,DevService}.luau`, **new** `Systems/ProgressService.luau` (milestone unlocks for zones + classes, SelectClass), `Systems/TreeService.luau` (BuyTreeNode), `Systems/SolarService.luau`, `Systems/VoidService.luau`, `src/shared/Config/{Trees,Space}.luau` (balance), `tests/**` |
| 2 gameplay | **new** `src/server/Systems/{StarService,NebulaService,MoonService,CometService,ConstellationService}.luau`, **new** client `Controllers/{ResourceController,GalaxyController,MoonController,CometController,ConstellationController,ActivityController}.luau`, existing `EssenceService`, `RuneService`, `EnergyService`, `TitleService`, `EssenceController`, `GateController`, `CharacterController` |
| 3 world | `src/server/Systems/WorldBuilder.luau`, `src/server/World/**`, `src/client/Controllers/AtmosphereController.luau` |
| 4 GUI | `HudController`, `MenuController`, `BoardsController`, `NotifyController`, **new** `Controllers/TreeController.luau`, `src/client/UI/**` |
| 5 VFX | `src/shared/Effects/**` (incl. the bodies of `Space.luau` and `ClassAura.luau`, keeping their signatures), `AuraController`, `WorldFxController` |

Lead-owned (ask in your final message for changes): `Types.luau`, `Net.luau`, `Config/{init,Currencies,Zones,Classes}.luau`, `Util/*`, `StateController`.

## New contracts

**StateService** additionally mirrors attributes `Class` and `AuraPower` and fires
`StateService.changed: Signal<Player>` after every mutate (ProgressService listens to it).
Counters (`data.counters`) are bumped by the activity services through `StateService.mutate`.
Space currencies, trees, galaxy and classes are **never reset** by Ascend or Transcend.

**Formulas** (agent 1) adds `galaxyTotalLevel(galaxy)`, `galaxyLevelXp(stage, level): BigNum`,
`treeNodeCost(def, level): { {currency, amount: BigNum} }`, `requirementProgress(data, req):
(current: number, target: number, met: boolean)` (used by gates, class cards and the server),
`voidFeedCounter(currency): string`, `voidGain(amount: BigNum, voidMult, previousLogTotal?):
(reward: BigNum, updatedLogTotal: number)`, `auraPower(essence: BigNum, bonus): number`.
The VoidFeed preview reads `previousLogTotal` from
`state.data.counters[Formulas.voidFeedCounter(selectedCurrency)]`, then calls `voidGain` with the
offered amount, `state.stats.space.voidMult`, and that saved total. A missing counter represents an
unused feed currency. Display the first return value. The server awards the increase in the
conversion curve and saves the second return value (log10 of one plus lifetime fed for that
currency) with the same transaction. Earlier saves keep their balances and begin tracking from
their first feed under this rule.

**Server activity services** (agent 2) validate everything server-side: zone unlocked, player
inside the zone region / within range of the anchor, rate limits, and per-player spawn ids.
`ActivityGain` drives floating numbers.

**World anchors** (agent 3; everything under `Workspace.World`, same anchor rules as before):
```
Fields/star_field             top face = star landing area (attribute FieldId)
Fields/nebula_field           top face = drift area for nebula wisps
Galaxy/Core                   Part at the centre of the Galaxy Core (≈14 studs above the feed ring)
Pads/GalaxyFeed               cylinder: stand inside to feed
Moon/Node1..Node10            node positions (top face = ground)
Comets/Landing1..Landing8     possible crash sites (top face = ground)
Pads/SolarFocus               cylinder: the sunbeam focus
Void/Singularity              black-hole centre;  Pads/VoidFeed cylinder in front of it
Constellation/Pad1..Pad9      flat cylinders on the peak
Trees/<treeId>                invisible plaza Part (~100 x 1 x 80); LookVector points from the
                              entrance into the plaza; top face = tile height
Boards/Galaxy, Boards/VoidFeed, Boards/Classes   (same board anchor format as before)
Gates/<zoneId>, Zones/<zoneId> for every new zone (same format as before)
```

**Effects** (agent 5): `Effects.Space` (`star`, `nebulaWisp`, `collect`, `moonNode`, `mineHit`,
`mineBreak`, `cometIncoming`, `cometImpact`, `cometClaim`, `constellationPad`,
`constellationComplete`, `galaxy(anchor) -> GalaxyHandle`, `voidFeed`, `solarCharge`) and
`Effects.ClassAura.apply(character, classId, getPower) -> cleanup`. Signatures are in the files.

## Done means
`scripts/check.ps1` passes; the whole loop works in Studio (milestone unlocks, every island
activity, every tree, galaxy evolve, class switch with live aura scaling); screenshots of each
new thing from ~18 studs behind the player.
