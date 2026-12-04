# Phase 12 Round 2 mesh QA

## Visible-primitive guard

Run `lune run tests/VisibleWorldPrimitives.spec.luau` from the repository root. The scan uses the actual polygon-world builders and fails if any offending parts remain. Pass `--report` to print the same paths without failing. The largest bounding-box face must exceed 20 square studs and transparency must be below 0.6. Client Output also accounts for local transparency and logs each offending instance once. Mapped board faces and the framed lift and altar lettering faces are explicit exceptions. Invisible colliders and anchors clear the visibility threshold.

The initial 188-part report is in `build/phase12-agent3-r2/primitives-initial.log`. It is grouped by floor in `docs/phase12/notes.md`.

## Studio client profile for the lead

1. Open `build/phase12-agent3-r2/Phase12-Agent3-R2.rbxlx` and keep Allow Mesh / Image APIs enabled. Set the Workspace string attribute `ProfileBakedHydration` to `desktop` in Properties. Start a local server with one separate client. The profile uses the real desktop scheduler limits and the client's actual memory counters.
2. Start at floor 1. Take the first lift to floor 2 and stand at its exit until the client logs `[BakedMeshProfile]`. Copy the full line into `docs/phase12/notes.md`. It records time from first floor-2 admission to completion, admitted/failed/capped visuals, and baseline, settled and sampled peak client memory. A stable 0.75-second confirmation comes after the reported settle time. The queue is sampled every 250 ms.
3. Restart the playtest with `ProfileBakedHydration` set to `phone`. The attribute exercises the phone scheduler limits on the current host. Use a physical phone for a hardware memory measurement when available. `GraphicsMeshParts` is reported when category tracking is enabled. [Roblox Stats](https://create.roblox.com/docs/reference/engine/classes/Stats)
4. On each client, travel from the lift to Twilight, then cross the upper route and return. Repeat on floor 3 at Astral. Meshes should appear directly when ready along paths, retaining walls, board plinths and field paving. Output should contain zero `[PrimitiveAudit]` warnings. Save the matching wide views alongside the lead's Round 2 images.
5. In a separate fallback test, disable Mesh APIs or use a test environment where a bake fails. The authored recovery surfaces should appear only after a confirmed failure. A healthy cold load, radius eviction and a phone limit must keep substitutes invisible.

The headless comparator is `lune run tests/tools/profile-floor2-hydration.luau`, optionally followed by `phone`, `hub`, or both. It exercises the real scheduler, packed decoder and Luau mesh-build path against the world harness. The results report simulated Lua heap and payload size. Studio's `clientMB` and `GraphicsMeshParts` measure engine and renderer memory.
