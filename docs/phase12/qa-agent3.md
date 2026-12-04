# Phase 12 QA for agent 3

The gate sign already had its authored world CFrame on the server. The floating-board tracker could sample the tagged gate Model before its Sign arrived. In that state the Model had no `PrimaryPart`, and its `WorldPivot` was not a replicated anchor. Later animation could use that provisional pivot and move the assembled gate to the field center. Gate motion now waits for a descendant `PrimaryPart` and uses the Sign itself. Independently framed boards use the crest as their model pivot and continue to bob around the face. Client visuals mount with an explicit weld offset.

## Preview and placement evidence

- Studio playtest place: `build/phase12-agent3/Phase12-Agent3.rbxlx`.
- Headless placement report: `build/phase12-agent3/frame-placements.csv`. Regenerate with `lune run tests/BakedFramePlacement.spec.luau --report`.
- Blender frame preview: `build/screenshots/phase11/blender/agent3/props-board-frame.png`. This is the existing crest, arch, inlay, wings and footing used by the preview place.
- Owner's field views: `build/refs/phase12/user-01-overview.webp` and `build/refs/phase12/user-05-center-glitch.webp`.

The headless placement spec checks 441 baked anchors across 63 frames: 14 gates, 14 gameplay boards, 23 info boards, three directories, four lift destination signs and five altar plaques. It also simulates delayed gate replication, checks that the crest follows a bob, restores the resting pose under Reduced Effects and exercises the origin and detachment diagnostics. The broader placement audit reported zero origin or bounds warnings in the built world.

## Studio checklist for the lead

Save captures under `build/screenshots/phase12/lead/agent3/`.

| Check | Pass condition | Capture |
| --- | --- | --- |
| Play on a fresh client. Use the overhead angle from owner captures 01 and 05, then walk across the middle of Pale Hollow's essence field. | The paving and essences are clear around `(0, 5, 0)`. There is no crest, inlay, roof, label or overlapping glow in the center. | `01-pale-field-clear.png` |
| Walk to the Pale Hollow, Rune Sanctum and Aura Shrine gate signs. In Client Explorer expand `Workspace.World.Gates.<zone>.Sign.BoardFrame`. | `Swept Crest Arch`, `Neon Crest Inlay` and `District Crest` each have one `Local Baked Visual` at the anchor. Together they frame the sign from front and side. Labels remain readable, and the footing is stationary through a full bob. | `02-floor1-route-signs.png` |
| Ride the lifts and check all remaining gate signs. On floor 2 visit Storm Spire, Starfall Isle, Twilight Field, Lunar Crater, Comet Reach and Rift. On floor 3 visit Astral Field, Solar Array, Nebula Drift, Void Singularity and Constellation Peak. | On each approach the trim follows its own local face. Check all four `Lift Destination` signs at the three floors' terminals. Their compact frames stay above the lift openings. | `03-floor2-gate-lifts.png`, `04-floor3-gate-lifts.png` |
| Check a directory, info board and upgrade board on each floor, and at least one altar plaque. Switch Reduced Effects on and off nearby. | The arch, inlay, crest and face move together and return to their rest pose. Use one board action during motion. Each stationary plinth stays below its face. | `05-board-motion.png` |
| Use a second client and repeat a floor change and a return to Pale Hollow. With streaming enabled, leave the board render radius and return. | Board frames hydrate once per anchor after returning. Both clients keep a clear center, and Output contains no `[BakedMesh]` origin, bounds or detachment warnings. | `06-stream-return.png` |
| In a local fallback test with Mesh APIs unavailable, walk the path and one lift approach. | Authored path fallback paving becomes visible, collision is unchanged and open-ring prop proxies leave the opening clear. Restore Mesh APIs and confirm the successful meshes replace their fallback visuals. | `07-mesh-fallback.png` |

Studio capture and live streaming sign-off remain with the lead.
