# Phase 14 Floor 2 Studio checklist

Use [Phase14-Agent2.rbxlx](../../build/Phase14-Agent2.rbxlx) or the latest Rojo build. Run in Play mode with Mesh and Image APIs enabled. Use a local profile and the existing allow-listed Studio chat commands. The captures below are suggestions for recording the final playtest.

| Check | Expected result | Capture |
| --- | --- | --- |
| Fresh profile, then `/asc 2`. Ride the first lift at X 76, Z -76. | The lift exits at the arrival plaza facing Twilight Field. Twilight unlocks with Galaxy at 2 Ascensions. Before that milestone, the existing travel preview allows a visit and the field remains unavailable. | `floor2-lift-arrival.png` |
| Collect Essence in Twilight Field at 2 Ascensions. Buy a level on the plaza Essence Upgrades board and check the Pale Hollow board. | Twilight uses the existing x25 field multiplier. Both boards show the same purchase and effect level. | `floor2-field-and-upgrades.png` |
| Visit the Prime altar on the west side of the plaza at 2 and then 5 Ascensions. | The Prime altar and its info board sit together near Twilight Field. The existing 5-Ascension requirement controls rolls. | `floor2-plaza-prime.png` |
| Start near X 42, Z -67 and follow the signs on foot without jumping. Walk each spur into its activity. | The trail climbs continuously through Galaxy / Starfall Isle, Storm Spire, Lunar Crater, Comet Reach and the Rift. The pavement and inlays meet across every seam. The five junctions lead onto their activity courts. | `floor2-trail-aerial.png`, `floor2-rift-summit.png` |
| Walk the trail at 2 Ascensions. Advance to 5, 8 and 10 while watching the approaching signs and inlays. | Galaxy and Storm Spire light at 2. Lunar, Comet and Rift light at 5, 8 and 10 respectively. Later sections stay muted, and their gate signs show the existing requirements. | `floor2-locked-and-lit.png` |
| Use a desktop client and a phone-sized client, including a streaming round trip to another floor. | Marker text stays within the sign frames. The main route and arrows hydrate after returning. Lighting reflects each client's own unlocks. The active terrain shows no flash of prototype geometry. | `floor2-phone-trail.png` |
| Return through the first lift, then ride the Floor 3 lift at X -76, Z 48 in both directions. Teleport to Twilight and each terrace. | Both shafts and exit directions are clear. Each zone spawn lands on supported ground facing the relevant activity. | `floor2-both-lifts.png` |

## Implementation and verification

- Twilight Field and the Prime altar share the landing district. The plaza reuses the existing Essence Upgrades catalog. The five inclines rise 80 studs and include separate short spurs toward each activity.
- Floor 2 Blender terrain, slate paths, markers and inlays use the existing packed-mesh pipeline. No Roblox asset upload is required.
- All 27 Lune specs passed, including the visible primitive audit. Normal polygon mode and explicitly forced Terrain mode passed the map audit. The floor 2 bake contains seven render chunks and 66 collision tiles with 1,446 collider parts. The shared `scripts/check.ps1 -Fix` passed strict types, Selene and StyLua. Rojo built the local place successfully.
- Studio visual and movement checks remain open. Agent 5's local Studio launch closed with `0xC0000005` before play mode.

## Files changed

- Floor 2 route and world layout under `src/server/World` in `FloorTwoLayout`, `MountainRoutes`, `Layout*`, `Cosmos`, `CosmosScenery`, `FloorPlazas`, `Masonry`, `PlazaFinish`, `Routes` and `TwilightField`.
- Per-player trail lighting in `src/client/Controllers/MountainTrailController.luau`. Zone order, Twilight's milestone and Prime's location in `src/shared/Config/Zones.luau` and `RuneAltars.luau`.
- Terrain generation and audits in `TerrainHeights`, `WorldTerrain`, `MapTerrainAudit`, `MapPaths` and `MapConnectivity`. Floor 2 map chunks and collision in `src/server/World/MapMesh` and the packed map and bounds in `src/shared/Mesh`.
- Floor-specific collision baking in `assets/vfx-src/map/bake_collision.py`. Route export and regression coverage in `tests/tools/export-map.luau`, `tests/FloorTwoMountain.spec.luau` and `tests/WorldMap.spec.luau`.
