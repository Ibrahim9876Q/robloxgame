# Phase 12 - owner playtest feedback (2026-12-04)

Owner, after walking the live game: "the game is amazing right now!" Keep everything that works
(polygon map, Blender trees and frames, essence, runes, lifts, UI). Fix the items below.

Owner screenshots: `build/refs/phase12/user-01..05-*.webp` - open every one before starting.
(04 has red arrows showing which way the rune boards should face.)

## Owner feedback (verbatim, lightly cleaned)

1. "In the middle there is something that is glitched" (user-01, user-05: the pink/teal frame lying in
   the centre of the essence field). LEAD FOUND THE CAUSE: every zone gate sign's Blender BoardFrame
   (`Workspace.World.Gates.<zone>.Sign.BoardFrame` - Swept Crest Arch, Neon Crest Inlay, District Crest)
   is positioned at world origin (0, 5, 0) instead of on its sign. All gate frames are stacked there.
2. "I don't want anything that is not rendered in Blender."
3. "I don't like the pathways, they are not smooth, remake them in Blender."
4. "The bright rectangles - I don't like them either, they don't fit." (the white neon border strips
   around the field, the plazas and the board courts.)
5. "The floating boards (Floor 1 Directory etc.): when you stand far away they don't load, but up
   close they do. I only wanted that for when you don't meet the requirements - they should all load
   from far away."
6. "The directory boards have bad UI, fix them and make them much better." (user-03: plain black
   panel with a few lines of text.)
7. "In image 4, re-orient the things to what I said, also do this for the rest: all the upgrades
   should face towards the area you get the things to upgrade them for." Rune Upgrades / Runes /
   Rune Index boards face the rune altars; Essence Upgrades faces the essence field; every floor's
   upgrade boards face the activity that earns that currency (Energy -> storm pad, Stardust -> star
   field, Nebula -> nebula field, etc.).
8. "I really like the map, but the brick feels out of place." (brick courts under boards, brick
   ramps and plazas.)
9. "The centre also feels out of place - it should be midnight black or blue so the essences stick
   out." (the pink/purple checkered essence field; essence orbs are green.)

## Rules (unchanged)

AGENTS.md, docs/phase11/blender-first.md. Blender first for every visible 3D object; bake to Luau data;
client-side hydration through the existing BakedMesh pipeline (server places anchors/colliders only).
Live games need "Allow Mesh / Image APIs" (now ON). Keep primitive fallbacks. Budgets: parts <= 9000,
lights <= 48, keep unique meshes modest. Map audits and every Lune spec must still pass.
check.ps1 -Fix clean, no mojibake, do not commit, never upload, never paid generators.
Coordinate in docs/phase12/notes.md (append-only, date + agent). If you hit a usage limit you resume
in the same thread - continue, do not restart.

## Ownership

| Agent | Owns |
|---|---|
| 1 | Remaining primitive-built decor -> Blender: lantern/lamp posts, Arrival Seal, rune altars, lift portals, spawn monument, statues, torii, benches/props still built from Parts (`World/Props.luau`, `World/Decor/Fixtures.luau`, `World/SpawnMonument.luau`, altar/lift builders). Audit what is still primitive-only and visible. |
| 2 | Layout + orientation (`World/Layout*.luau`, board sites, `World/PaleHollow.luau` and the other zone files), remove brick + neon rectangle borders (`World/PlazaFinish.luau`, `World/Masonry.luau`, `World/MapPaths.luau` builders), midnight field look, integrate agent 5's path/plaza/field meshes, collision, MapAudit/WorldMap specs. |
| 3 | Gate frame glitch + mesh pipeline (`src/client/Mesh/*`, `BakedMeshController`, `World/Decor/Boards.luau` frames, `World/Routes.luau` gate signs). Add a QA check that no Local Baked Visual sits far from its anchor / at origin. |
| 4 | Board UI: far loading (`src/client/UI/BoardPlates.luau`, `WorldPanels.luau`, `BoardsController.luau`), directory/info/route boards redesign. |
| 5 | Blender art: smooth pathways (curved ribbons, cosmic stone with crystal/rune edging), plaza and board-court decks replacing brick, midnight essence-field surface (deep black/blue glass with faint star flecks; essence must pop). Render previews, bake data, hand off to agent 2. |
