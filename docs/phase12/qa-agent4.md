# Phase 12 Studio QA for boards

Items 5 and 6 cover the upgrade and activity boards, three floor directories, field guides, 14 district routes, and the rune altar side panels. The authored front of each board is the reading face. The world owners control its orientation.

## Studio checklist

- [ ] Use a clean Studio test profile. From Pale Hollow, face the Floor 1 directory from 60, 90, and 120 studs. Walk through the 72-stud interaction boundary in both directions. The title, cards, icons, descriptions, and chips should stay visible. Look back from the rune approach and confirm the face still renders when the camera and character are at different distances.
- [ ] Check the Floor 1 directory begins on Floor 1. The Pale Hollow and Rune Sanctum show **OPEN**. Aura Shrine shows **LOCKED** and **230M Essence**. Approach and select Floor 2, Floor 3, and Floor 1 using mouse and touch. Check that all destination cards fit, the selected tab is distinct, and switching pages has no effect on travel or unlocks.
- [ ] Ride both lifts. Repeat the distance test from the arrival areas for Floor 2 and Floor 3. Floor 2 has six cards ending at The Rift. Floor 3 has five cards ending at Constellation Peak. Check the nearest readable front of each route and information board while walking the approaches. Lift destination lettering should stay visible along the shaft approach.
- [ ] Check a locked district route, its field guide, and its activity board from both near and far. Look for a lock icon and the actual requirement. While facing the district from beyond 72 studs, use `/unlockall` to confirm the board reveals its content and all directory chips update on the next snapshot. On a separate clean test, earn Aura Shrine's milestone normally and repeat the transition.
- [ ] Check the first Ascension Upgrades lock and the first Transcendence Upgrades lock. After meeting the prerequisites, inspect Essence, Rune, Energy, Ascension, and Transcendence upgrade cards from the side where players earn each currency. Approach with funds and exercise Buy 1 and Max. Check Classes, Achievements, Rune Index, Title Shrine, Galaxy Core and Void Feed. Their full faces, interaction, and progress should work after walking away and returning.
- [ ] Inspect the Essence Collecting, Teleport & Lifts, Starter Runes, and Titles & Rarities guides. On Floors 2 and 3, include Moonstone Mining, Nebula Siphoning, and the Celestial Runes guide. Check desktop and phone emulation for clipped titles, crowded chips, and unreadable requirements. Recheck the first and final lines of the longer rune and rarity guides from close range.
- [ ] Compare both rune altar side panels between a locked altar and an unlocked one. The side panels remain readable after leaving the odds billboard's range. The floating odds return on approach and update with the altar.
- [ ] With streaming enabled, walk or ride away until a route streams out, then return. Repeat after respawn. On the client, confirm the board returns once with the current state. For a clickable board, inspect the same SurfaceGui moving from its anchor into PlayerGui and back. Inspect `Phase9GuiPeak` on PlayerGui while opening menus nearby and check Studio output for budget warnings or duplicate mounts.

## Preview and capture paths

The PNGs are headless layout previews drawn from the Luau UI trees. The 60-stud sheet uses a straight-on 1080p projection at a 70-degree vertical field of view with substitute fonts. Use Studio for final font, perspective, lighting, occlusion, and input checks.

- `build/screenshots/phase12/agent4/directories.png` shows all three directory pages and open and locked cards.
- `build/screenshots/phase12/agent4/guides-and-routes.png` shows guides and the two Aura Shrine route states.
- `build/screenshots/phase12/agent4/60-studs.png` shows the projected board labels at 60 studs.
- Save Studio captures alongside these files as `studio-floor1-near.png`, `studio-floor1-far.png`, `studio-floor2-far.png`, `studio-floor3-far.png`, `studio-route-locked.png`, `studio-route-open.png`, and `studio-phone.png`.
