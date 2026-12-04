# Phase 12 round 2 landmark QA

## Blender previews

- [Storm Spire, conduit foundation, and upper plinth](../../build/screenshots/phase12/blender/agent1-r2/storm_assembly.png)
- [Galaxy Dais and Starfall Paving](../../build/screenshots/phase12/blender/agent1-r2/starfall_assembly.png)
- [Earthrise](../../build/screenshots/phase12/blender/agent1-r2/earthrise.png), [oblique view](../../build/screenshots/phase12/blender/agent1-r2/earthrise_oblique.png)
- [Upgrade Tree Portal foundation, stairs and landing](../../build/screenshots/phase12/blender/agent1-r2/portal_assembly.png), [Rift approach](../../build/screenshots/phase12/blender/agent1-r2/rift_stairs.png)
- [Constellation observatory and Star Map Floor](../../build/screenshots/phase12/blender/agent1-r2/constellation_assembly.png)
- [Nebula Drift Basin and approach](../../build/screenshots/phase12/blender/agent1-r2/nebula_assembly.png)
- [Collector Court](../../build/screenshots/phase12/blender/agent1-r2/collector_court.png), [heliostat](../../build/screenshots/phase12/blender/agent1-r2/heliostat.png)
- [Void Event Horizon and Singularity Platform](../../build/screenshots/phase12/blender/agent1-r2/singularity_assembly.png)

Agent 2 owns the Starfall and Nebula surface call sites. Agent 5 owns the baked slabs at those sites and the tree portal foundation. The existing field and portal colliders still establish their walkable levels. Fifteen upper prop designs were exported, including refreshed stair designs. The `props12` group now has 82 packed layers.

## Lead Studio checklist

- [ ] Join on desktop and phone, take the lift to Floor 2, then immediately pan around the landing. Check for a clear lift opening, fully seated art, and no placeholder blocks while art loads or streams out. Repeat on Floor 3.
- [ ] Walk through Starfall and Nebula. Confirm pickups stay above the art and the original paving and basin-approach collider heights still work. Check the Galaxy Feed prompt and that the dais edge meets the terrain cleanly.
- [ ] Look toward Earthrise from the lunar mining nodes. Check continent placement, the cloud bands, and the blue limb from the approach and at grazing angles.
- [ ] Cross the Storm Spire area. Confirm the plinth and conduit are visible, the yellow induction rings are separated, and charging starts on the same energy pad.
- [ ] Walk each Upgrade Tree Portal stair and landing, and the four Rift approach steps. Check the toe of the stair, return arrival, and doorway trigger. The tree portal's additional Blender foundation shares the source collider top with the first stair.
- [ ] Trace a constellation. Check the three-by-three pad layout, the next and completed feedback, and that movement across the Star Map Floor registers at the original elevations.
- [ ] Charge at Solar Focus and check the individual heliostats still rotate around their axles. Check the Void Feed animation terminates at the same singularity center and the accretion art rotates independently of the horizon.
- [ ] Inspect an altar, lift guard, monument, and waterfall in normal play and after a deliberate mesh-API failure in a disposable place. Their source proxy parts must stay hidden during a normal load and when culled. Failure-only fallbacks are allowed in the deliberate failure run.

Reproduce the prop renders with Blender 5.2 headless and `--python assets/vfx-src/props12/build_upper_landmarks.py -- preview`. Use `-- export` to rebuild the Blender, FBX, and raw mesh data. Run `lune run assets/vfx-src/pack_world_meshes.luau props12` to regenerate that group, then use `check.ps1 -Fix` to normalize the shared bounds table.

## Automated verification

- `check.ps1 -Fix`, all 16 Lune specs, the Terrain-mode map audit, the server baked-decor audit, and the streaming regression passed.
- The default primitive audit found zero non-exempt large visible Parts. The polygon map audit measured 6,102 Parts and 20 lights.
- Blender reimported all 15 landmark FBXs with matching triangle counts. The packed round trip matched all 164 world assets at 2,102,987 source bytes under the coordinated 2,125,000-byte ceiling.
- The integrated Rojo build is at `build/EssenceIncremental-phase12-agent1-r2.rbxlx`. Studio visual and traversal checks are pending.
