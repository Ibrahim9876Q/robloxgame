# Owner directive: design everything in Blender first (2026-12-04)

Owner: "Make the trees more complicated and higher poly, tell codex agents to design everything in
Blender before pushing to the game, same with VFX."

## Rule (applies to every agent from now on)

Every 3D thing that goes in the game - trees, props, rocks, crystals, board frames, floating
atmosphere shapes, 3D VFX shapes (rings, slashes, ribbons, shards, aura shells) and the map itself - is
MODELLED IN BLENDER FIRST, previewed (rendered) and judged, THEN baked into the game. No more building
detailed objects out of Roblox primitive Parts in code. Simple helpers (invisible hitboxes, anchors,
lights, attachments, SurfaceGui faces) stay as parts.

## How to use Blender (all agents can)

- Headless, from your shell: `"C:\Program Files\Blender Foundation\Blender 5.2\blender.exe" -b
  --factory-startup --python <script.py> -- <args>` (works; tested by the lead). Agent 5 may also use
  the live Blender through its MCP server. Keep your bpy scripts in `assets/vfx-src/<area>/`.
- Always render preview PNGs (Eevee or Workbench, a few angles, on a dark background) to
  `build/screenshots/phase11/blender/<agent>/` and look at them before baking. Iterate until it
  genuinely looks good (stylised, readable, the old game's quality bar - build/refs/phase9/capture-*).
- Save the .blend and an FBX of every asset to `assets/models/<area>/` (optional owner upload later).

## How it reaches the game (no uploads needed)

- Bake each mesh to a Luau data module (quantised positions, triangle indices, per-vertex colours,
  optional normals/UVs) under `src/shared/Mesh/Data/<area>/<name>.luau`.
- `src/shared/Mesh/BakedMesh.luau` (OWNED BY AGENT 3 - write it first and post the API in notes.md):
  `BakedMesh.part(data, props?) -> MeshPart?` builds the mesh once per data module with
  AssetService:CreateEditableMesh / AddVertex / AddTriangle / AddColor + SetFaceColors (or per-vertex
  colours) -> AssetService:CreateMeshPartAsync(Content.fromObject(mesh)), caches the template MeshPart,
  and returns Clones (clones share the mesh - cheap). `BakedMesh.available()` reports whether
  EditableMesh works; everything pcall-wrapped; callers keep a primitive-part fallback when it fails.
  Agent 2's MapMesh should use the same loader/format (agent 2: read this and align).
- Budgets: keep each tree variant ~1.5k-4k triangles (owner wants higher poly), props 200-1.5k, map
  chunks <= 5k; instance by cloning; total unique EditableMesh memory modest (cap unique meshes ~60).
  Collision: CollisionFidelity Box/Hull for decor, CanCollide off for canopies/small props.

## VFX

- 3D VFX shapes (aura shells, rings, slashes, ribbons, crystal shards, swirl ribbons, rune glyph
  meshes) are modelled in Blender and baked the same way, using Neon/ForceField materials and
  transparency, animated in code.
- 2D flipbook sprites: render them FROM Blender (the video 2 method: animate the effect in Blender,
  render each frame on black and on white, derive alpha from the difference, pack 4x4 sheets) instead of
  only drawing with Pillow. These still need the owner to upload, so code keeps built-in fallbacks.
