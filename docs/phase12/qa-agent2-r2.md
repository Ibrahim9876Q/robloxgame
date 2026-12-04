# Phase 12 Round 2 map integration QA

All three Essence fields use midnight meshes. The invisible foundation and tile tops remain aligned with the collection marker, and the octagonal curb still defines the spawn inset. Paving, stairs, courts and lift approaches use the Blender templates, with the original server walk surfaces hidden.

## Files changed

- `SurfaceArt.luau`, `MapPaths.luau`, and `PlazaFinish.luau` mount floor-wide visual anchors and keep paving collision transparent.
- `FieldPaving.luau`, `Masonry.luau`, `PaleHollow.luau`, `TwilightField.luau`, and `AstralField.luau` share one invisible Essence field contract. `NebulaDrift.luau` applies the slender Blender deck to the separate basin approach.
- `IslandLandscape.luau` mounts the three Blender basin-water surfaces over their original invisible elevation markers. `TerrainPaving.luau`, `MapConnectivity.luau`, `CosmosScenery.luau`, and `MapAudit.luau` include invisible walk surfaces in clearance, reachability, and scenery reservations.
- `tests/WorldMap.spec.luau` checks all three field planes, the seven path anchors, and the visual-to-collider top on the courts, plazas, and lift approaches.
- The terrace and board plinth mounts are in agent 3's Routes and board builders. The portal step, landing and altar mounts are in agent 1's builders. Placement conventions and ownership are in [notes.md](notes.md).

## Preview files

- `build/Phase12-Agent2-R2.rbxlx` is the Rojo build for the Studio walk-through.
- `build/screenshots/phase12/blender/agent5-r2/01-twilight-midnight.png` and `02-astral-midnight.png` show field finish and pickup contrast.
- `build/screenshots/phase12/blender/agent5-r2/03-solar-causeway-aerial.png` and `04-solar-stepped-ramp-close.png` show the new upper causeway and terraces.
- `build/screenshots/phase12/blender/agent5-r2/05-starfall-court-and-foundation.png` and `06-star-and-nebula-fields.png` show courts, approaches and upper field silhouettes.
- `build/screenshots/phase12/blender/agent5-r2/07-terrace-and-plinth-kit.png` and `08-polygon-basin-water.png` show the reusable stone kit and basin surface.

## Automated verification

- `scripts/check.ps1 -Fix` and all 16 Lune specs passed. The polygon audit reported 6,102 parts, 20 lights, 58,870 paving clearance samples, and 7,631 field clearance samples.
- WorldMap passed with generated Terrain and polygon ground. The large-primitive audit found zero non-exempt Parts. Mesh streaming, the mesh queue, and all 164 packed asset round trips passed.
- Replicated mesh source is 2,102,987 bytes. The mesh pipeline owner raised the packed-source check from 2,000,000 to 2,125,000 bytes for the Round 2 assets.

## Studio checklist

- [ ] Start a fresh local playtest with Mesh / Image APIs enabled. Compare floors 1 and 2 to the lead's Round 1 captures. Re-enter both upper floors from a lift and through teleport. The paths, plaza slabs and fields should load as meshes without flashing checker tiles or plain blocks.
- [ ] Walk the Solar Array approach, the district stairs, the Rift steps, and the tree-portal landings without jumping. Check that the mesh and walk plane stay aligned at each tread, each landing and both ends of the lift approach.
- [ ] Collect Essence at Pale, Twilight, and Astral. Check a whole circuit including the edge tiles. On the server, each plot should have one invisible queryable `Field Foundation`, 32 invisible queryable `Honed Plot Tile` parts, and eight invisible non-queryable `Basalt Curb` markers.
- [ ] Compare the ground-height fit of the new board feet and retaining walls in the upper districts. From above, check the Nebula Basin approach and the water fit in each basin.
- [ ] Repeat upper-floor arrival in phone emulation and at desktop scale. Check Agent 3's hydration profile output for failures. Inspect the route, plinth, portal, and field colliders in the server tree while the client has mounted the corresponding meshes.
