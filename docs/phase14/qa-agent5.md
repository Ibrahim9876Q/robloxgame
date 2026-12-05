# Phase 14 Studio checklist for agent 5

## Spawn monument

- [ ] Join at Pale Hollow and turn toward the monument. The floating **ESSENCE INCREMENTAL** wordmark should read from arrival. Playtime is on the left, Progress above, and Robux Spent on the right. Leave visible space between the title crest and the upper board.
- [ ] Walk up the middle and approach from both sides. Check that the dark backing and trim stay behind the lettering, the ice-blue, violet, and gold frame accents are distinct, and the frame does not cover a row or toggle.
- [ ] On desktop and a phone preset, tap or click each leaderboard toggle and scroll its rows. Check the frame and text at the viewing distance where players can use the panel. Test the top Progress board from the same approach as the other two.
- [ ] Walk far enough for the monument to leave the visible area, then return. Confirm the sign and each of the three frames hydrate again with no detached visuals. In a test copy with mesh rendering unavailable, verify the title and all three board surfaces still show their content.

## Ascension Mountain

- [ ] Take the lower lift to Floor 2 with a profile that has just unlocked it. Confirm the arrival is level and the Twilight Essence field, Essence upgrades, and Prime Rune altar are easy to find before starting the climb.
- [ ] Walk the spiral at normal speed from the plaza to Galaxy, Storm Spire, Lunar Crater, Comet Reach, and the Rift. Take each terrace spur. Check the inside and outside edges for holes, visible gaps, abrupt steps, floating slabs, or terrain covering the route.
- [ ] Check each sign faces the incoming player and its lettering fits inside the stone backing. The ground arrows should point uphill along the route. Check that the arrows sit against the incline and the inlays follow both edges without flickering at joints.
- [ ] Compare a newly arrived player with one who has unlocked later sections. Verify the next available path is clear and locked rails, arrows, and signs appear dim only for the player who has them locked.
- [ ] Return to Floor 1, then travel back to Floor 2. Check that the seven Floor 2 terrain chunks, three slate chunks, and five trail inlays hydrate and that the output has no missing mesh or detached anchor warnings. Repeat the arrival and first ramp on a phone preset.

## Art and verification

- Blender source and FBX exports are in `assets/models/phase14/`. `floor2.blend` contains the terrain, routes, and inlays. The modeling and export scripts are in `assets/vfx-src/phase14/`.
- The spawn sign, leaderboard frame, segment marker, and trail arrow each have a separate emissive layer. Their runtime data is in the `props12` bake group. Floor 2 paving and route inlays use `paths12`. Terrain and collision use agent 2's existing map pipeline with the same Floor 2 export.
- Blender previews are in `build/screenshots/phase14/agent5/`. Review `spawn-front.png`, `spawn-three-quarter.png`, `floor2-aerial.png`, `floor2-cliff.png`, `floor2-arrival.png`, and `floor2-wayfinding.png`.
- Headless world checks found one title, three leaderboard frames, five signposts, twenty arrow markers, and eight paving and rail meshes at their authored anchors. The map audit started in polygon mode with 29,706 render triangles across all floors.
- The full project type, lint, and format checks passed, as did all 27 Lune specs. The optional packed-mesh audit matched the mesh payloads and failed its repository-wide size limit. The limit is 2,125,000 bytes, Phase 13 was already at 2,453,544 bytes, and the integrated Phase 14 run measured 2,474,721 bytes.
- Rojo built both local place formats. Roblox Studio exited with `0xC0000005` launching either one. The interactive checks above remain open. The Roblox build reads the baked data directly and requires no asset upload.
