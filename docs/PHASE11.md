# Phase 11 - "Make it look like a real game"

The owner playtested the Phase 10 build and was blunt: the map "looks so ass", bland, glitched, a
plain circle with long bridges; the trees "look awful"; everything is too dark; boards are out of
place; the UI "looks like AI slop". This phase fixes all of it. Every agent reads this whole file
first, then its own prompt, then `docs/phase11/notes.md` (shared notes, see "Working together").

## References (look at them, do not skim)

- `build/refs/phase11/user-01..10-*` - the owner's screenshots of what is wrong NOW:
  - 01: spawn view. Too dark, flat, empty sky. Default Roblox player list top-right (replace it).
  - 02: aerial of floor 1 spawn plaza. Boards are flat rectangles; trees are grey sticks.
  - 03: Essence Upgrades / Ascension boards. Owner: "the essence and upgrade boards are the wrong
    way around". They face AWAY from the essence field the player farms in; the player standing in
    the field sees their backs/edges. Turn the board pair so their faces look at the field the player
    stands in (and at spawn), with their explanation boards beside them facing the same way.
  - 04: "things all over the place" - Classes & Auras info board, Aura Classes board and the
    Upgrades board are skewed, overlapping each other and trees.
  - 05: "things out of place" - Floor 1 Directory, Achievements board and a pillar/beam overlap;
    a tree pokes through a board.
  - 06: same area from behind - Achievements and Floor 1 Directory boards collide, a tree grows
    through them, Teleport Lifts board half hidden.
  - 07, 08: floor 2 and floor 3 hubs: a flat grey/brown disc, long thin bridges, nothing on it,
    "the floors are glitched and the map is just a circle".
  - 09: the bottom buttons (keep this style; it is good).
  - 10: spawn: boards are plain black slabs, dark, empty.
- `build/refs/phase9/capture-01..13.png` (+ `capture-contact.png`) - the owner's PREVIOUS game, the
  quality bar for both the MAP and the UI. Study it: warm saturated lighting, pink cherry-blossom
  trees, red torii gates, stone stairs and terraces at different heights, lanterns everywhere, brick
  and stone paths, glowing green altars, a giant red swirling portal, glowing signage, dense themed
  props, nothing empty. UI: crisp, square, full panels with thick strokes, nothing thin or floaty.
- `build/refs/phase10/*` - the UI reference crops from that same game (ported in phase 10).
- `build/refs/phase11/video-notes.md` - notes from the three YouTube videos the owner sent
  (lighting recipe; baking VFX into flipbooks; drawing VFX textures with code in white layers).

## What the owner asked for (verbatim intent, all of it is required)

1. Atmosphere: more effects, brighter, more brightness overall, more colour, "add more things in the
   atmosphere, add more vfx and neon things floating around or swirling, add a bunch more moving
   things in the atmosphere to make it more alive".
2. Trees: "look awful and should have like swirls around them to make them more appealing".
3. Boards: essence/upgrade boards the wrong way around (see 03); things out of place (04, 05, 06);
   "make the boards not just like pure square, add floating animations, make them look better".
4. Runes: "add a mini animation at the bottom corner and make it more satisfying".
5. Map: "so bland", emphasise it, more appealing, more colours, height variance, more themed
   objects, floors glitched, "it shouldn't have long bridges, it should have a bigger base area and
   smaller bridges with everything not seeming so out of reach, don't make them too much closer but
   make the map overall bigger to a big circle with small bridges, and make it more themed, make it
   more hilly, like in the video of my other game".
6. UI: "more crisp, make it square, make the actual UI components look more fuller, make them
   sharper, right now it looks like AI slop, make every UI look more fuller like in my other game,
   do it for all of the game's UI".
7. Leaderboard: replace the default one, colour-themed with the player's class.

## Art direction (shared by everyone)

- Night-sky cosmic theme stays, but LIT: think dusk festival, not a dark room. Every zone has a
  signature colour pair (keep the existing zone accents) and that colour shows up in its neon trim,
  lanterns, foliage, particles and ground decals.
- Foliage: no grey sticks. Trees get full canopies (blossom-pink on Pale Hollow, cyan crystal on
  Twilight, gold on Solar, violet on Void, etc.), glowing leaves/fruit, and a slow swirl of motes or
  ribbon trails winding around the trunk.
- Height: terraces, stairs, ramps, raised platforms, hills. No floor is a flat disc.
- Density: every 20 x 20 stud patch the player can see has something in it (prop, lantern, plant,
  crystal, sign, path detail). Nothing floats unanchored; nothing clips through anything else.
- Motion: something moves everywhere you look (floating crystals, orbiting rings, drifting motes,
  swaying banners, bobbing board frames, rising wisps) but cheap (see budgets).
- UI: square corners (0-4 px), thick dark strokes (3-4 px at 1080p), full-bleed gradient fills,
  bold Montserrat Heavy/Black Italic text with 2-3 px stroke, no thin 1 px lines, no translucent
  "glass" panels, no large empty padding. Match refs/phase10 + phase9 captures exactly.

## Budgets (do not break them)

- World <= 9000 parts (raised from 6000 for the bigger map; use MeshParts/unions sparingly, prefer
  fewer bigger parts + decals/textures), <= 48 lights (<= 4 shadowed).
- Particles: total enabled Rate across the world <= 400/s; every ambient emitter is culled by
  distance (only within ~250 studs of the camera) and halved/disabled by Reduced Effects.
- Client per-frame code: no allocations; animate with TweenService or one shared RenderStepped loop
  per controller with preallocated tables.
- PlayerGui <= 3000 descendants.
- `src/server/World/MapAudit.luau` and `tests/WorldMap.spec.luau` must still pass (update them for
  the new layout - agent 2 owns them).

## Ownership (each agent edits ONLY its files; new files go in its folders)

| Agent | Area | Owns |
|---|---|---|
| 1 | Lighting + atmosphere + ambient life | `World/Lighting.luau`, `Controllers/AtmosphereController.luau`, `Controllers/WorldFxController.luau`, `shared/Effects/Ambient.luau`, `shared/Effects/CosmicStreams.luau`, new `shared/Effects/Atmosphere/*` |
| 2 | Map layout, floors, bridges, terrain/hills, board PLACEMENT | `World/Build.luau`, `FloorPlazas`, `IslandLandscape`, `Routes`, `MapPaths`, `MapBounds`, `MapConnectivity`, `MapAudit`, `CosmosGround`, `FieldPaving`, `PlazaFinish`, `SpawnMonument`, every zone file (`PaleHollow`, `TwilightField`, `AstralField`, `StormSpire`, `StarfallIsle`, `NebulaDrift`, `ConstellationPeak`, `LunarCrater`, `CometReach`, `SolarArray`, `VoidSingularity`, `Rift`, `RuneSanctum`, `AuraShrine`, `CosmosCourts`, `CosmosScenery`, `Cosmos`, `TreePortal`), `tests/WorldMap.spec.luau`, new `World/Layout.luau` |
| 3 | Themed props, trees, board FRAMES + float | `World/Props.luau`, `World/ModelKit.luau`, `World/Masonry.luau`, `World/Surfaces.luau`, new `World/Decor/*` |
| 4 | All 2D UI, leaderboard, rune corner animation, board SurfaceGui content | `src/client/UI/**` (all), `Controllers/HudController`, `MenuController`, `BoardsController`, `RuneController`, `NotifyController`, `VipChatController`, new `Controllers/LeaderboardController.luau` |
| 5 | Flipbook VFX textures + players, tree swirl FX, rune-roll VFX | `assets/textures/flipbooks/**`, `assets/vfx-src/**` (generator scripts), new `shared/Effects/Flipbook.luau`, new `shared/Effects/Swirl.luau`, new `shared/Effects/RollBurst.luau`, `shared/Effects/Aura*.luau`, `ClassAura*.luau`, `Controllers/AuraController.luau`, `shared/Config/Assets.luau` (add nil-safe flipbook id slots only) |

Shared files (`Types.luau`, `Config/*`, `Net.luau`) - small additive edits only, and say so in
notes.md. Never reformat a file you do not own.

## Interfaces between agents (build to these; if you need a change, write it in notes.md)

- `World/Layout.luau` (agent 2, write it FIRST - within your first hour - and post in notes.md):
  ```lua
  Layout.islands(): { { id: string, floor: number, center: Vector3, radius: number,
      theme: string, accent: Color3, accent2: Color3 } }
  Layout.heightAt(position: Vector3): number?   -- ground Y at an XZ point, nil if off-map
  Layout.decorSlots(islandId): { { cframe: CFrame, size: Vector3, kind: "tree"|"prop"|"lantern"|"cluster" } }
  Layout.boardSlots(): { [boardName]: CFrame }  -- final board placement, faces the player approach
  ```
  Agent 2 places boards; agent 3 decorates them; agent 3 fills `decorSlots` with themed objects.
  Keep 6+ studs clearance between decor slots and boards/paths/altars.
- `World/Decor/init.luau` (agent 3): `Decor.build(worldFolder, Layout)` - Build.luau (agent 2) calls
  it once after the islands exist. `Decor.frameBoard(boardModel, accent)` - wraps a board with a
  non-rectangular frame (angled corners, crest, side pillars, neon trim) and tags it for float.
  Trees: `Decor.tree(cframe, theme)` returns a Model; it attaches `Swirl` from agent 5.
- `shared/Effects/Swirl.luau` (agent 5): `Swirl.attach(part: BasePart, color: Color3, opts?) -> () -> ()`
  (cleanup). Spiral ribbons/motes winding up a trunk or pillar; cheap; LOD + reduced effects aware.
- `shared/Effects/Flipbook.luau` (agent 5): `Flipbook.emitter(parent, sheetId: string, opts) -> ParticleEmitter`
  using `ParticleEmitter.FlipbookLayout = Grid4x4`, `FlipbookMode`, `FlipbookFramerate`; tinted by
  `Color` (textures are drawn WHITE). Falls back to a built-in sparkle texture when the id in
  `Config/Assets.luau` is nil (not uploaded yet).
- `shared/Effects/RollBurst.luau` (agent 5): `RollBurst.play(frame: GuiObject, rarityColor: Color3,
  tier: number)` - 2D burst/flash/ring inside a UI frame, used by agent 4's rune corner animation.
- Floating boards: agent 3 tags board models with CollectionService tag `FloatingBoard`; agent 1's
  WorldFxController bobs/tilts every tagged model client-side (one loop, culled by distance).
- Ambient life: agent 1 reads `Layout.islands()` (replicated as attributes on
  `Workspace.World.Islands/<id>`: `Center`, `Radius`, `Accent`, `Accent2`, `Theme`) to theme each
  island's particles and floating objects.

## Working together

- `docs/phase11/notes.md` is the shared channel. Append (never rewrite others' lines) dated entries:
  what you built, the exact API, anything you need from someone else, and "DONE: <item>" lines.
  Read it at the start, after every major step, and before finishing. If another agent asked you for
  something in your area, do it.
- If an interface is not there yet, code against the documented signature with a guarded require
  (`script.Parent:FindFirstChild(...)`) so your part still builds alone.
- Do not wait idle: build your own area fully, then integrate.

## Done means

- Owner's 7 points all addressed in your area, checked against the reference images.
- `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check.ps1 -Fix` clean, Lune tests pass
  (`lune run tests/<file>` for each spec you touched).
- No mojibake: edit files with UTF-8 preserved; `grep -rlE 'Ã|Â|â€' src` finds nothing.
- Do NOT commit. End with: files changed, what you verified, what is left, and anything the owner
  must upload (list each PNG path under assets/ and what it is for).
- Never upload to Roblox, never use paid generators, never open the Studio windows named
  "Essence Incremental" or "Superperson987612's Place". If you want a Studio look, build your own copy:
  `rojo build default.project.json -o build/QA<agent>.rbxlx` and open that file.
