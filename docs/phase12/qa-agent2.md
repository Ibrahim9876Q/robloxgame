# Phase 12 map QA for the lead

The paving art comes from agent 5's Blender bake. The server keeps the audited walk surfaces and the client mounts the visual meshes. The new fronts aim toward each earning activity and turn toward its main approach.

## Changed files

- Board sites and court placement in `Layout.luau`, `PaleHollow.luau`, and the arrival court section of `FloorPlazas.luau`.
- Paving and field finishes in `PlazaFinish.luau`, `SurfaceArt.luau`, `FieldPaving.luau`, `Masonry.luau`, `CosmosCourts.luau`, `StarfallIsle.luau`, and `NebulaDrift.luau`.
- Ribbon mounting, collision and clearance in `MapPaths.luau`, `IslandLandscape.luau`, `TerrainPaving.luau`, `MapConnectivity.luau`, `CosmosScenery.luau`, and `MapAudit.luau`.
- Regression coverage in `tests/WorldMap.spec.luau` and the orientation table in `docs/phase12/notes.md`.

## Preview files

- `build/screenshots/phase12/blender/agent5/01-pale-hollow-aerial.png` and `02-pale-field-orb-level.png` for court placement and drop contrast.
- `build/screenshots/phase12/blender/agent5/03-rune-causeway-sweep.png` and `04-rune-ribbon-low.png` for the curved ramp and stone treads.
- `build/screenshots/phase12/blender/agent5/05-arrival-plaza-compass.png` and `06-upper-field-finishes.png` for the upper floors.
- `build/Phase12-Agent2.rbxlx` for a local Studio playtest. The PNGs are Blender renders and show the commissioned paving.

## Automated verification

- All 15 Lune specs passed. WorldMap also passed with generated Terrain and with Blender polygon ground, including the deliberate buried-surface regressions. The polygon audit checked 59,051 paving samples and 7,631 field samples.
- The seven world-space ribbon chunks share the expected floor groups. WorldMap verifies that their server colliders are invisible and queryable and that the Pale Field art is separate from the drop raycast surfaces.
- `scripts/check.ps1 -Fix`, mesh streaming, and the packed-mesh round trip passed. The packed mesh source came to 1,996,856 bytes, under its 2 MB cap.

## Studio checklist

- [ ] Start a fresh playtest with Allow Mesh / Image APIs enabled. From spawn, compare the upper camera and eye-level views to owner references 01, 02 and 05. The field should read as midnight blue with soft inlaid detail, and the green drops should be easy to distinguish across the field. Check the field, board courts, plaza edges and lift approaches for bright strips or brick.
- [ ] Walk a circuit through Pale Field, including the edges of the collection area. Collect drops in several rows and verify they keep spawning. Check that the north and south paths join the same flat field height without a lip. In the server tree, verify the queryable `Field Foundation` sits at Y=0.18, `Honed Plot Tile` has its flat top at Y=0.225, and all eight `Basalt Curb` parts remain non-queryable.
- [ ] Walk from the field into Rune Sanctum as in owner reference 04. Rune Upgrades and the Starter Runes panel should face the starter altar. Rune Index and the Advanced Runes panel should face the advanced altar. The faces should come into view from the center approach. Walk up the steep treads and down each transition without jumping, and inspect the turns and joins at ankle height.
- [ ] Stand inside the Pale field and check Essence Upgrades and Upgrades from the activity side and from the spawn path. Inspect the frames and feet of the rotated boards for terrain intersection. Repeat at Moonstone Mining and Void Conversion, where the new positions sit on sloped terrain.
- [ ] Use the built-in Studio dev commands (`/devhelp`, `/unlockall`, `/tp <zone>`) to verify every floor in the [orientation table](notes.md#2026-12-04-agent-2-board-orientation). Check each board front from its earning area and the main approach. Give extra attention to the Storm Ring, the Starfall landing field and Galaxy Feed Ring, the Nebula wisps, and the Constellation tracing pads.
- [ ] Use the actual lifts in both directions. Walk both upper arrival plazas and the paths to each tree court. Check the compass detail, seamless path joins, clear landings, flat tree tiles, and unchanged entry triggers.
- [ ] Inspect a causeway on the server and client. The server slabs remain anchored, transparent and collidable. The client ribbons should be visible with no collision or query participation. Travel between floors and back, including on a phone viewport, and check that the transition restores the correct meshes.
- [ ] Repeat with Mesh / Image APIs disabled. The paths should show their dark slate fallback on the client, the deck and field should stay visible and walkable, and Pale Field should continue to spawn and award drops. Confirm that the output stays within 9,000 parts and 48 lights.
