# Phase 15 - owner feedback (2026-12-04)

Owner likes the floor 2 map and the leaderboards. Live game = commit f0bf244. Owner's save was reset.

## Items (owner's words, cleaned)

1. **Swap Rebirth and Ascension mechanics.**
   - **Rebirth becomes the bulk layer with permanent upgrades.** Baseline 1M Essence per rebirth; you
     can rebirth many at once (e.g. 100M Essence -> 100 rebirths), and the per-rebirth cost keeps
     rising so totals scale (players can reach millions of rebirths). Rebirths give a spendable
     currency/points used on **Rebirth Upgrades** that never reset on rebirth (like today's ascension
     upgrades). Show "Rebirth x N" with the preview count before confirming.
   - **Ascension becomes the single-step layer with the multiplier.** One ascension at a time, grants a
     permanent boost shown as `current boost -> next boost` (what the rebirth board shows today).
   - The old Ascension Upgrades board/tokens become the Rebirth Upgrades board/points (repurpose,
     don't duplicate). Explicit reset/keep lists in Config. Schema bump + migration that converts
     existing ascension tokens/upgrades fairly. Rebalance so it feels good; write a pacing table.
2. **Ascension progress bar is too generous**: 7,000 of 100M shows 48%; owner wants ~7-8% there.
   Use a steeper curve, e.g. `(log10(cur)/log10(req)) ^ k` with k chosen so 7e3/1e8 ~= 7.5% and the
   bar still reads sensibly near the end. Spec it.
3. **Teleport menu**: list only Floor 1 / Floor 2 / Floor 3. A locked floor shows `Floor 3 ?` and
   nothing else (no sub-islands). Areas inside a floor appear only once unlocked, then you can
   teleport to them.
4. **Floor access gating**: you cannot go up to floor 2 until you meet its first area's requirement
   (Twilight Field: 2 ascensions after the swap - keep the same threshold intent) - lifts and
   teleports refuse with a clear message; same for floor 3.
5. **Floor 2 directory platform** is big, empty and off-centre: centre it on its plaza and fill it
   (directory board + decor).
6. **Prime Rune and the other floor-2 runes**: much more VFX (swirls, orbiting glyphs, beams) - Blender
   meshes + particles, within budgets.
7. **Upgrade trees** on Starfall Isle, Lunar Crater, Comet Reach: hidden entirely until unlocked, and
   each must feel different, not three copies of the same tree. Give each its own gimmick and look.
   Example the owner gave: Lunar Crater becomes a physical activity - pick up moon rocks/ore in the
   crater, carry them to a refinery, deposit for Moonstone, spend on lunar upgrades (inspired by a
   coal-mining minigame). Comet Reach and Starfall Isle get their own distinct mechanic/visuals too.
8. **Upgrade-tree teleporter appears 3 times on floor 2** - keep exactly one, in the main lobby.
9. **Titles and Classes in one UI** (one menu with two tabs/segments; one dock button).
10. **Bottom dock still not crisp**: shop, tree, teleport, classes icons look odd. Simplify every icon
    to clean, bold, single-shape glyphs like the Runes icon; pixel-crisp at all sizes.
11. **Shop redesign** (lead is making a Figma reference): animated, more effects, sections; the
    "Ascension / Skip Ascension / Luck Surge" items move to their own section; keep the token boosts
    section the owner likes; more game passes / products that fit the game; a toggle at the top to
    switch prices between Robux and Tokens (1:1 value); fix the broken emoji/box glyph next to prices;
    real Robux icon (rbxasset://textures/ui/common/robux.png or equivalent) and a proper token icon.
    Product/pass ids stay nil until the owner creates them - list what to create.

## Rules
AGENTS.md, blender-first. Server authoritative; purchases only via ProcessReceipt (idempotent).
check.ps1 -Fix clean, all Lune specs, no mojibake, do not commit, never upload, never paid
generators. Coordinate in docs/phase15/notes.md. Resume in the same thread after usage limits.

## Ownership
| Agent | Items |
|---|---|
| 1 | 11 (shop: config, products/passes, Robux/Token toggle logic, icons, then the visual rebuild from the lead's Figma reference in build/refs/phase15/figma/) |
| 2 | 4, 5, 7 (lunar mining activity gameplay + hiding locked trees + Comet/Starfall mechanics), 8 |
| 3 | 1 (server/config/formulas/migration, rebirth upgrades server), coordinate UI with 4 |
| 4 | 2, 3, 9, 10, plus the Rebirth/Ascension board + menu UI for item 1 |
| 5 | 6, art for 7 (distinct looks for the three areas, moon rocks, refinery), dock icon art help for 4 if asked |

## Added mid-phase (owner screenshots in build/refs/phase15/)
12. `user-01-shop-bad.webp` - the current shop the owner dislikes (blocky white icons, flat cards, grey
    unrendered price glyph). Agent 1: rebuild to the Figma reference.
13. `user-02/03`: glitched UI at the bottom - (a) the activity pad labels on the ground ("Storm Charge",
    "Galaxy Feed", field plates) render as dark boxes with clipped text/bars; redesign them as clean
    progress plates that never clip, readable from the approach; (b) the bottom dock gets cut off at the
    bottom edge on shorter viewports (labels missing) - keep it fully on screen with a safe-area
    margin at every window size. Owner: agent 4.
