# Phase 13 equipped aura QA

The source library is `assets/models/phase13/title-auras.blend`. Each title has two origin-centered FBX exports and two corresponding Luau bakes under `src/shared/Mesh/Data/vfx/`. The two Blender review angles for each title, the contact sheet, and the Studio capture are under `build/screenshots/phase13/blender/agent5/`.

## Studio checklist

1. Open `build/Agent5-Phase13.rbxlx` or build the current workspace with `scripts/studio-test.ps1`. Start Play, switch to the server context, and run `game.ServerStorage.DevCommand:Invoke("title", "<id>")` for each row. The command grants and equips on the server. Capture the character from behind and from the side with the title and odds visible.

   | Studio ID | Base odds | Equipped effect to check | Baked triangles |
   | --- | ---: | --- | ---: |
   | `nebula_sovereign` | 1 in 25,000,000 | Violet and teal planets orbit inside opposing ribbons. Two planets have visible rings. | 1,024 |
   | `starfall_oracle` | 1 in 50,000,000 | The gold and blue astrolabe turns behind the player as stars fall through its orbit. | 854 |
   | `event_horizon` | 1 in 100,000,000 | The orange and violet accretion disc tilts around an opaque, dark center. | 1,324 |
   | `quasar_heart` | 1 in 250,000,000 | Two opposed pink-white jets widen and contract around a cyan coil. | 2,082 |
   | `chrono_rift` | 1 in 500,000,000 | Mint and gold clock faces turn in opposite directions. The three hands remain legible. | 867 |
   | `genesis` | 1 in 1,000,000,000 | Gold and rose ribbons expand at the feet and fan upward while seed crystals circle the body. | 2,267 |
   | `the_absolute` | 1 in 10,000,000,000 | A white-violet hexagonal halo turns behind the player as six pairs of rays converge. | 2,118 |

2. Watch `EssenceAura.AuraOrigin` in the client Explorer during a cold equip. The seal and overhead label appear first. Both MeshParts appear together after hydration. Confirm the title still has a seal and motes if a mesh fails. To simulate a failure in a disposable copy, return `nil` for one `title_*` request at the top of `BakedMesh.part`.
3. Switch rapidly during the first hydrate, then re-equip a cached title, unequip it, and reset the character. Expect one `EssenceAura` folder per equipped title and no orphaned meshes, emitters or secondary attachments.
4. Toggle Reduced Effects while a full aura is visible. Expect the compact static seal and title label with zero title MeshParts and zero title emitters. Toggle back and verify normal motion resumes. With a second title slot, equip one of the new titles in slot 2 and check the ankle motes.
5. Start a two-client test. Observe another client's full aura nearby, walk beyond the full-detail range, then return. Expect the compact version at distance, full detail when near, and removal when Hide Other Auras is enabled. Repeat with a late join and respawn.
6. Check camera zoom, walking and jumping on R6 and R15. In the phone simulator confirm the avatar and overhead label are legible. For the full roll, announce and collection checks, see `qa-agent4.md`.

## Verification recorded

- In a local Studio client session, the workspace aura modules hydrated both real MeshParts for all seven titles. Every pair was anchored and had collision, touch, query and shadows disabled. The R15 rig showed The Absolute's two meshes animating and following the avatar when moved. The capture is `the-absolute-studio.jpg`.
- An R6 fixture verified The Absolute's foot alignment, full-size nameplate clearance, reduced layout and cleanup.
- All seven kept a static seal and label with zero meshes and emitters in Reduced Effects and distant modes. All seven mounted the lightweight ankle effect in slot 2. Each full aura used one emitter at 8–18 particles per second, with a maximum configured lifetime of 1.24 seconds.
- A Studio test with delayed baking and one rejected half confirmed that changing titles during warmup leaves no stale pair, and the failed title keeps its seal, label and one emitter.
- Blender produced 14 previews and successfully reimported all 14 colored FBXs at their authored origins. The Lune geometry spec validated 10,536 baked triangles, and the other Lune specs, strict analysis, Selene and StyLua passed.
- Studio exercised the current aura modules in a temporary client harness inside the offline PerfTest place because the newly built place did not connect to the Studio bridge. The server grant-and-equip path in the newly built file, the two-client/controller settings checks, and the phone visual pass remain open.

## Assets

The meshes load from the baked Luau data and require no upload. The auras reuse the existing Blender flipbook sources at `assets/models/vfx/flipbook-library.blend`. The optional texture uploads are `sparkle_core.png`, `star_core.png`, `orb_core.png`, `crackle_rim.png`, `rune_core.png`, and `shockwave_body.png` under `assets/textures/flipbooks/`. If the owner uploads them, their image IDs use the corresponding fields in `src/shared/Config/Assets.luau`. Built-in sprites cover the unset fields.
