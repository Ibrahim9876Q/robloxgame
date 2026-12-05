# Phase 15 Studio checklist for agent 5

Run in a local Studio playtest. Use an authorized Studio profile and `/devhelp`. View each activity from the normal walking approach and an elevated camera angle.

## Prime Rune

- [x] Enter Floor 2 with two Ascensions and approach Prime. Its requirement remains visible and the new swirl, glyphs, streams, and vortex motes stay off while the altar is locked.
- [x] Set five Ascensions and approach again. Two tapered swirls counter-rotate around the crystal, five diamond glyphs orbit above it, and two curved beams feed into it. The rune stats and milestone panels remain readable from the approach.
- [x] Stand in the opening circle. Rune openings still award Rune Dust, and the existing burst pulses the altar. Continuous particles total 36 per second in standard effects on Prime, including nine new vortex motes.
- [x] Toggle Reduced Effects while standing nearby. Prime changes to one static swirl, zero orbiting glyphs, zero new beams, and 16 particles per second, including three vortex motes. Turn the setting off to restore standard effects.
- [x] Leave Floor 2 and return. Prime's effect holder is removed and returns as a single holder with both swirls. On Floor 1, Starter has its original idle effect.
- [ ] Repeat the approach on a phone preset and with a second local client. Check both the unlocked and locked appearance. Walk past the 132-stud activation range plus its 16-stud exit buffer while staying on Floor 2, then return and check for one holder.

Prime is the only existing Floor 2 altar. The effect follows the altar's `Floor = 2` attribute, so any later Floor 2 altar gets the same treatment using its own config colors.

## Starfall Isle, Lunar Crater, and Comet Reach

- [x] At Starfall, the brass armillary is visible beyond the star field. Receive Stardust in the field and check that the field remains clear of the new prop.
- [x] Approach the lunar refinery and check that the lit conveyor faces the arrival side. Pick up a rock with the normal prompt, confirm that the Blender mesh moves with the character and the carry HUD shows `1/4`. Deposit at the refinery. The carry mesh and HUD go away and the Studio wallet gains 3 Moonstone from the single rock.
- [x] At Comet Reach, check the cyan split-blade radar and all eight two-layer fractured ice rings. The rings hydrate at their landing sites and leave the target centers clear.
- [x] After the Comet marker appears at a rim, approach the landing, wait for impact, and hold the salvage prompt. A normal claim awarded 25 Comet Shards in the Studio test.
- [ ] On a phone preset, check the three landmarks remain distinct against the surrounding neon, and check that the rock and conveyor are legible near the interact range. Verify that the ore remains readable if EditableMesh fails to hydrate.

## Integrated UI spot checks

- [x] At 7,000 of 100M earned Essence, the HUD displayed 7.48%. With exactly 100M Essence, the world board displayed `REBIRTH x 100` and `+100`.
- [x] Fresh Teleport showed Floor 1, `Floor 2 ?`, and `Floor 3 ?`. At two Ascensions, Floor 2 opened with Twilight Field visible and Lunar Crater and Comet Reach absent.
- [x] The Auras dock button opened Titles & Classes with both tabs. All seven dock buttons fit in the 1857 × 993 test viewport.
- [ ] Continue through [the full agent 4 UI checklist](qa-agent4.md) and [the agent 3 prestige checklist](qa-agent3.md) for device, confirmation, persistence, and multi-client coverage.

## Art sources

The Blender project files and FBX exports are in [assets/models/phase15](../../assets/models/phase15). The checked-in meshes load from the game's baked data. Roblox asset uploads are unnecessary. The reproducible Blender generator is [model_activity_art.py](../../assets/vfx-src/phase15/model_activity_art.py).

Rebuild with Blender in background mode, then run the phase's pack step.

```powershell
blender --factory-startup -b --python-exit-code 1 --python assets/vfx-src/phase15/model_activity_art.py --
lune run assets/vfx-src/pack_world_meshes.luau phase15
```
