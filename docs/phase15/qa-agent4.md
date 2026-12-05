# Phase 15 Studio checklist for agent 4

Agent 5 can run this in the integrated Studio place. Use an authorized Studio profile and use `/devhelp` for available controls. Use a fresh profile for the first prestige and discovery checks, plus a second client to compare player-specific state. Test on desktop, a narrow landscape window, and a notched phone in portrait and landscape with Reduced Effects both on and off.

## Prestige and progress

- [ ] On a fresh profile, compare the world Rebirth and Ascension boards with their matching **Stats** shortcuts. Rebirth starts at `Rebirth x 0` with the action disabled. Ascension shows the permanent preview `x1 → x2.5` and starts disabled.
- [ ] Stay out of the Essence field and use `/give essence 7000`. The first Ascension goal is 100M earned Essence. The HUD reads **7.48%** and the world and menu bars fill to the same value. Repeat near 90M and the exact requirement using the reference table below.
- [ ] On a fresh profile holding exactly 100M Essence with no Rebirth Point bonuses, both Rebirth views show `Rebirth x 100` and `+100` points. Select the action and verify that the balance and wallet remain the same until confirmation. Cancel once, then confirm. Confirm the server result toast and wallet show the awarded points and the preview drops to zero.
- [ ] Arm a Rebirth confirmation while below the next bulk count. Grant enough Essence to cross the next threshold. The new quote appears and requires a new confirmation. Exercise larger counts and verify count, point gain, currency balance, and action text fit at phone size.
- [ ] Verify Rebirth resets carried Essence and Essence upgrades and preserves earned Ascension progress. Use **Upgrades** from the Rebirth view and verify it opens the Rebirth tab. The existing world upgrade board reads **Rebirth Upgrades**. Buy a level, Rebirth again, and verify the level remains and the point balance updates.
- [ ] Ascend once from the world board and once from the menu on the following run. Check that each action advances one Ascension, updates the current and next boost together, and shows the permanent boost in the toast. Check that the reset clears the relevant progress while Rebirth Points and Rebirth Upgrades survive. Verify the player retains the earned multiplier after Transcendence. [Migration and reset cases](qa-agent3.md)

Only Ascension uses the new display curve. For positive goals above one Essence, the fill is the clamped ratio of current and goal base-10 logarithms raised to **3.54**. The bar is empty at or below one Essence and full at the target. Eligibility still uses the server's requirement and exact earned amount.

| Essence earned | Fill with a 100M goal |
| ---: | ---: |
| 0 | 0% |
| 7,000 | 7.48% |
| 1M | 36.12% |
| 10M | 62.33% |
| 90M | 97.99% |
| 99M | 99.81% |
| 100M | 100% |

## Floors and travel

- [ ] Open Teleport on a fresh profile. Only Floor 1, `Floor 2 ?`, and `Floor 3 ?` are visible initially. Locked headers are disabled and display just the floor name and question mark. Open Floor 1 and verify that only unlocked destinations are shown and that **Go** reaches the right spawn.
- [ ] With the menu open, reach the two-Ascension unlock for Twilight Field. Floor 2 becomes expandable on the next state update. Twilight Field appears and Lunar Crater and Comet Reach stay hidden until each qualifies. Verify a floor can collapse and that opening a different floor collapses the previous one.
- [ ] Reach the first Transcendence and check Floor 3 and its unlocked areas. Verify both clients see their own unlocks. Check the denial message and unchanged position when travel is refused. [Floor access cases](qa-agent2.md)
- [ ] Travel on touch and keyboard/gamepad. Check that the fade clears after travel and Reduced Effects travels without the fade. Close and reopen the menu after changing progression.

## Titles, Classes, and dock

- [ ] The seven dock buttons are Shop, Runes, Auras, Stats, Tree, Teleport, and Settings. The Auras button opens **Titles & Classes** with Titles selected. The in-world **View Classes** action opens the same window on Classes.
- [ ] Roll a title, switch to Classes during the roll, then switch back. Confirm the server-awarded result and collection are current. Check title equip, locked class progress, class selection, and equipped state. Repeat on a second player.
- [ ] Resize during a dock selection animation. Verify all seven tiles stay in one centered row, each caption and its outline fits, and there is a visible bottom margin at every test size. Hover or tap each tile near the bottom edge. Verify the glossy treatment stays inside the controls, each silhouette stays distinct, and the selected outline stays visible.
- [ ] Open Stats, Upgrades, Rebirth, and Ascension. Each subview highlights Stats in the dock. Confirm the dock clears selection on close and keeps touch controls clear in portrait.

## Activity plates

- [ ] Approach Storm Charge, Galaxy Feed, and a field plate with the respective activity zone locked. If a locked lift blocks the walk-up, compare two local Studio clients by setting up a progressed host and moving a fresh test client to the locked approach using Studio test facilities.
- [ ] Verify the camera-facing plate sits above the pad, with a single-line heading and separately readable requirement, current/goal amount, and fill. Inspect from the approach, alongside the pad, and at a low camera angle. Check both phone orientations for clipping and confirm the plate respects world occlusion.
- [ ] Advance the relevant milestone and check that the count and fill update together until unlock. The gate plate leaves once the zone unlocks. Walk out of range and back, and repeat after streaming the area out and in. Confirm no duplicate plates and no Client Output errors.

## File inventory

- Controllers in `src/client/Controllers` include `HudController.luau`, `MenuController.luau`, and `NotifyController.luau`.
- Prestige and Stats UI in `src/client/UI` includes `AscensionView.luau`, `RebirthView.luau`, `PrestigeView.luau`, `StatsView.luau`, `BoardViews.luau`, `UpgradeBoards.luau`, `StatNames.luau`, `HudStatus.luau`, and `HudWallet.luau`.
- Menu, travel, and dock UI includes `AurasView.luau`, `TitlesView.luau`, `ClassesView.luau`, `Navigation.luau`, `TeleportView.luau`, `Kit/Buttons.luau`, and `Kit/Glyphs.luau`.
- Activity UI includes `BoardPlates.luau` and `WorldPanels.luau`. The new plate takes over from `RequirementView.luau`.
- Progress math and tests are in `src/shared/Util/ProgressFraction.luau` and `tests/UiProgress.spec.luau`.
- Cross-agent contracts and check results are in `docs/phase15/notes.md`.
