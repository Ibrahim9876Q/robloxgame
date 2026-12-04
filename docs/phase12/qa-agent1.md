# Phase 12 Studio checklist for agent 1 props

Use the integrated Rojo place with Allow Mesh / Image APIs enabled. Test a desktop client and a phone-sized client. Run the fallback pass in a disposable local place with mesh APIs disabled.

## Blender review

- [Arrival Seal](../../build/screenshots/phase12/blender/agent1/arrival_seal_alternate.png) and [lantern](../../build/screenshots/phase12/blender/agent1/lantern.png)
- [Rune altar oblique](../../build/screenshots/phase12/blender/agent1/assembled_altar.png) and [front](../../build/screenshots/phase12/blender/agent1/assembled_altar_front.png)
- [Lift oblique](../../build/screenshots/phase12/blender/agent1/assembled_lift.png) and [front](../../build/screenshots/phase12/blender/agent1/assembled_lift_front.png)
- [Spawn monument with Essence Crown](../../build/screenshots/phase12/blender/agent1/assembled_monument.png)
- [District fixtures and scenery](../../build/screenshots/phase12/blender/agent1/gallery-3.png), [Aura Shrine arch](../../build/screenshots/phase12/blender/agent1/shrine_arch.png), [portal steps](../../build/screenshots/phase12/blender/agent1/portal_stairs.png), and [mineral cascade](../../build/screenshots/phase12/blender/agent1/waterfall.png)

## Playtest

- [ ] Spawn at Pale Hollow. Check the Arrival Seal from ground level and above. The ring should remain open, sit on the plaza, and avoid flickering or clipping with the deck.
- [ ] Walk the plaza and Rune Sanctum approach. Check that short lanterns show the post, hood, and glass. Compare light position and flicker with the owner captures. Check the district lanterns, torii, benches, statues, and crystal outcrops through streaming out and back in.
- [ ] Check the monument from the arrival spot and from the side. The full wordmark should read against the backing, with no flashing between it and the mesh. The crown and motes should be centered above the plinth. Step onto both retained foundation tiers and check for sinking or invisible walls.
- [ ] Visit Starter and Advanced Rune Altars and then Prime, Ancient, and Celestial. Verify color, both brazier pillars, the suspended crystal, and engraved dial. Walk in and out of the altar radius, roll with a valid balance, and test a locked or unaffordable roll. Check that the odds panel clears the tallest crystal facet and that the nameplate restores when the altar UI closes.
- [ ] Ride both lifts in both directions. Check approach footing, side and back guards, the open inward entry, the trigger, and the paired landing clear of the return trigger. Watch the column and guide rails crossing the floor midpoint, including their opacity and continuity.
- [ ] Enter the seven upgrade-tree portals and return. Check all six steps and the landing, the moving event horizon and its title, and the open passage. Check the Rift stair approach and Aura Shrine dial, including their original interactions.
- [ ] Check a district spring, mushroom grove, rune stone, and floating orb. The water should read as a continuous cascade, while only the orb bobs above its pedestal.
- [ ] Repeat the landmark route in a client with mesh APIs disabled. Look for open primitive rings, visible lantern glass and lit lamp, solid stair and lift floor surfaces, visible altar and monument backing, and unchanged triggers. Re-enable the APIs and look for replacement without overlapping fallback slabs.
- [ ] Watch client output for placement or hydration warnings, especially around the lift and altar. For nearby `props12/` anchors verify a client `Local Baked Visual` at the anchor. Compare against the server's transparent non-colliding visual anchors and retained collision helpers. The static targets remain at most 9,000 parts and 48 lights.

## Rebuild

Blender scripts and raw geometry live under `assets/vfx-src/props12/`; 34 Blender and FBX pairs are in `assets/models/props12/`. Use Blender 5.2 headless with `--python assets/vfx-src/props12/build_props.py -- preview` or `-- export`, then run `lune run assets/vfx-src/pack_world_meshes.luau props12`. The targeted pack updates the props12 payloads and only replaces their bounds rows. Sync or build the place through Rojo. The assets hydrate from the packed Luau data.

## Automated verification

- `check.ps1 -Fix` passed strict types, Selene, and StyLua. All 15 Lune specs passed, including the polygon world audit. The Terrain fallback audit also passed.
- The server placement audit counted 6,523 Parts and zero server EditableMesh calls. The map audit counted 20 lights, none casting shadows. The packed round trip matched all 132 world records at 1,996,856 replicated source bytes.
- The focused prop spec verifies 55 baked layers, the Arrival Seal pivot, lantern attachment, open ring fallbacks, and the original altar and lift colliders. Live Studio visual and traversal checks are pending.
