# Phase 12 round 2 - lead Studio audit (2026-12-04)

Round 1 landed well on floor 1 (committed 0cc521f): gate frames fixed, midnight field, smooth paths,
stone decks, Blender props, directory boards, far loading. Lead also raised the client mesh limits in
`src/client/Mesh/Hydrator.luau` (desktop 760 instances / 96 unique meshes, phone 420 / 56; over-cap
records on phones are hidden, never shown as placeholder blocks). Before that fix 31 decor pieces showed
as plain fallback blocks (pink boxes) - nothing may ever render as a fallback block in normal play.

Screenshots: `build/screenshots/phase12/lead-r1/floor1-overview.jpg`, `floor2-overview.jpg`.

## Still primitive and visible (client scan, parts > 20 sq studs, Transparency < 0.6)

Floor 2 (see floor2-overview.jpg - grey slabs, orange checker field):
- `twilight_field / Twilight Field Plot`: Honed Plot Tile x32 (Sandstone, the orange checker), Basalt Curb x8,
  Field Apron, Field Foundation - NOT converted to the midnight field.
- `District Approach`: Terrace Coping x8 (Limestone), Terrace Retaining Wall x8 (Rock) - the grey slabs.
- `BoardPlinth / Board Retaining Foot` x11, `Upgrade Court / Court Floor` x3, `Lift Terminal / Lift Approach` x2,
  `Prime Rune / Altar Court`, `Arrival Court / Arrival Plaza Foundation`, `rift / Portal Approach Step` x4,
  `Upgrade Tree Portal / Portal Foundation + Portal Landing` x3, `starfall_isle / Galaxy Dais + Starfall Paving`,
  `storm_spire / Conduit Foundation + Storm Spire + Upper Plinth`, `Earthrise` planet (Cloud Bank, Continent,
  Ocean Globe - SmoothPlastic).

Floor 3:
- `Astral Field Plot`: Honed Plot Tile x32, Basalt Curb x8, Apron, Foundation - midnight field not applied.
- `District Approach`: Curved Causeway x60, Terrace Stair x54, Terrace Coping x6, Retaining Wall x6.
- `Tree Court Approach / District Paving` x29, `astral_field / District Paving` x3, `BoardPlinth` x12,
  `Upgrade Court / Court Floor` x4, `Upgrade Tree Portal` x4 (+ landings), `Lift Terminal`, `Arrival Court`,
  `Ancient Rune / Celestial Rune Altar Court`, `constellation_peak / Star Map Floor`,
  `nebula_drift / Drift Basin + Approach`, `solar_array / Collector Court`,
  `void_singularity / Event Horizon + Singularity Platform`.

Floor 1 (looks right in game - these sit under the Blender decks; make sure they stay hidden or are
replaced): District Approach causeway/stairs/terraces, Altar Courts, plazas, District Paving.

Goal: on all three floors nothing visible is a plain primitive. Every field uses the midnight surface.
Every stair, causeway, terrace wall, court, plinth, dais, portal base and landmark is a Blender mesh
(server keeps invisible colliders). Add a Lune spec or audit that fails when a visible (Transparency < 0.6)
primitive Part larger than 20 sq studs is built in the world outside an explicit allow-list (helpers such
as SurfaceGui faces, hitboxes, light anchors).
