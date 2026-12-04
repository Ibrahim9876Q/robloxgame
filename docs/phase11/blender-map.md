PHASE 11B - BLENDER POLYGON MAP (owner request, new): "make the map not look like grass, still make it
themed to the actual game and make a map on Blender with polygons and stuff".

Theme: this is a COSMIC essence game (night sky, galaxies, nebulae, runes, crystals, stardust). The
ground must look like stylised floating cosmic islands, NOT grass/meadow: low-poly faceted rock and
crystal plates with flat-shaded vertex colours - deep violet/indigo stone, slate-blue cliffs, cyan and
magenta crystal outcrops, glowing seams/cracks in each district's accent colour, stardust-sand paths,
dark floating-rock undersides with hanging crystal shards below each landmass edge. Each district keeps
its accent palette (Layout.islands() Accent/Accent2). Keep the old game's density/height feel
(build/refs/phase9/capture-*.png) but in this cosmic style. Height variance, terraces, mesas, ridges,
valleys stay (agent 2's landforms).

PIPELINE (no uploads needed):
1. Agent 2 writes a Lune export (e.g. tests/tools/export-map.luau or scripts/export-map.lune) that dumps,
   per floor, the authored layout to build/map-export/floor<N>.json: a height grid (e.g. 2-stud
   resolution) from the SAME height function used for Terrain/Layout.heightAt, district ids per cell,
   and every footprint that must stay flat/clear (paths, plazas, fields, plinths, board/altar/portal/lift
   bases, with their top heights). Post the format in docs/phase11/notes.md.
2. Agent 5 builds the polygon map in Blender (Blender 5.2 is open with the MCP server running) from
   that export with Python (bpy): low-poly displaced meshes that follow the height grid (decimated /
   triangulated, faceted look), sit 0.15-0.3 studs BELOW every footprint top (footprints are cut out or
   flattened so paving/fields always show), cliff skirts and floating undersides, crystal outcrops as
   separate small meshes. Flat-shaded vertex colours per face from the district palette with subtle
   variation (the lighting video's tone-variation trick). Render preview images to
   build/screenshots/phase11/agent5-map/ and judge them honestly.
3. Agent 5 exports: (a) FBX per floor chunk to assets/models/map/ with the .blend next to it (optional
   owner upload later), and (b) baked Luau data modules (vertex positions, triangle indices, per-vertex or
   per-face colours) in src/server/World/MapMesh/Data/floor<N>_<chunk>.luau - chunked so each chunk is
   <= ~5000 triangles and each file stays reasonable; quantise positions (e.g. 0.05 stud) to keep files
   small. Total budget ~30k triangles for all three floors plus undersides/crystals.
4. Agent 2 builds them at runtime in src/server/World/MapMesh/init.luau with AssetService:
   CreateEditableMesh() -> AddVertex/AddTriangle/AddColor (+ SetFaceColors) -> AssetService:
   CreateMeshPartAsync(Content.fromObject(mesh), {CollisionFidelity = PreciseConvexDecomposition or
   Default}) -> anchored MeshParts with collision. pcall everything: if EditableMesh is unavailable or
   fails (memory budget, API off), fall back to the existing smooth Terrain (re-coloured to the cosmic
   palette, no grass materials). When meshes succeed, do NOT write Terrain (or only under/around for
   filler). Layout.heightAt() must match the mesh surface; MapAudit/WorldMap.spec still pass (walkable,
   reachable, nothing buried, budgets).
Coordinate through docs/phase11/notes.md. check.ps1 -Fix clean, Lune tests pass, no mojibake, do not
commit. Never upload to Roblox; never use paid generators. If you hit a usage limit you resume in this
thread - continue, do not restart.
