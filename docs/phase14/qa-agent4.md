# Phase 14 UI Studio checklist

Agent 5 can run these checks in a local Studio build. Use a fresh profile for discovery and unlock checks, and a progressed profile for capped, multi-currency, and third-floor checks. Run on desktop, a small phone in portrait and landscape, and a touch device for pinch. Use the authorized Studio chat commands from `/devhelp` to reach test states.

## Runes and altar boards

- [ ] Open Runes on a fresh profile. Undiscovered cards show `???` in the name and boost fields. The altar overhead odds and milestone reveal label also hide the name, while odds and rarity stay readable.
- [ ] Keep the panel open during a first drop. The rune name, actual boosts, and owned/needed count appear on the next state update. The overhead odds list reveals the name on that update even if the loot does not change Rune Luck.
- [ ] Check Rune of Dawn at 348, 1,599, 1,600, and above 1,600 copies. The current tuning gives `348 / 1600`, then a MAX badge at 1,600. Check a multi-boost rune to verify MAX waits until its last boost caps. Reopen or page the menu and confirm the same data.
- [ ] Compare two clients at the same altar. Each sees their own discoveries on both the cards and the overhead list.

## Upgrades and directories

- [ ] Use the Essence, Shards, Energy, Rune Dust, and Aether boards, and their matching tabs under **Stats → Upgrades**. Include the second Essence board in the floor 2 arrival plaza. Buy 1, buy Max, and use a reset that changes a level. The current effect, next effect, level, affordability, and cost refresh together.
- [ ] Compare Overcharge level 4 to level 5. The level 4 card shows `Energy  x1.94 → x2.29` with the current tuning. Check an additive upgrade at level zero, an unlock upgrade, and a capped card.
- [ ] Walk to each directory. Its header and all destinations match its own floor. Confirm open/locked labels update when a zone unlocks. On floor 2, confirm the ordering matches the route from the arrival plaza.

## Skill tree and dock

- [ ] A fresh profile gets an empty-state prompt and no currency tabs. Unlock Galaxy with zero Stardust and confirm only Galaxy appears. On a separate fresh profile, grant one Moonstone with `/give moonstone 1` and confirm Lunar appears with purchase gating intact. Spend or reset the only balance for a locked region and confirm its tab disappears.
- [ ] With all trees available, switch between each one. Check that the tabs reflow at phone sizes, long labels fit, and a portal opens its intended available tree. Check Shift/hold-to-buy-max and gamepad activation on a node.
- [ ] Drag from the background and from a node. Scroll around an off-center node, pinch around two fingers, and continue panning with one finger after a pinch. Confirm these gestures never buy levels. A click/tap centers the node and retains the detail card. Confirm a valid click still buys one level.
- [ ] Test the zoom buttons and Fit after zooming both ways, resizing, rotating the phone, switching tabs, and reopening the overlay. Check exit via the button, Escape, and gamepad Back. With Reduced Effects enabled, focus snaps into place.
- [ ] Inspect all eight dock buttons at desktop, compact landscape, and portrait sizes. Compare stroke consistency, sharp silhouettes, even gutters, text fit, and selected states. Open and close Stats, Upgrades, and Rebirth. Stats stays highlighted while one of its subviews is open.

## Prestige and progress

- [ ] Check the HUD and Ascension board at zero, around one Essence, mid-run, and at the exact requirement. Verify the bar and percentage advance together. With a 1e29 goal, a 1e12 balance gives about 41.38%. Confirm Transcendence, applicable large milestone bars, and Galaxy use scaled fill while preserving the raw progress text.
- [ ] Walk to the Rebirth board near the Pale Hollow Essence field, then open **Stats → Rebirth**. Confirm both show the same carried Essence, requirement, and current and next multipliers. A new profile previews x1 → x2.5 at 1M Essence. Verify the action is disabled below the requirement.
- [ ] Rebirth from the board, then from the menu at the next threshold. Verify both views show the reset wallet and new requirement on the next update. On the HUD, confirm earned Ascension progress is preserved. Check the Rebirth achievement card, reveal, and reduced-effects setting. Use the [server and persistence checklist](qa-agent3.md) for the remaining reset cases.

## File inventory

- Client controllers under `src/client/Controllers` — `BoardsController.luau`, `HudController.luau`, `MenuController.luau`.
- Rune discovery and progress under `src/client/UI` — `AltarPanelChances.luau`, `AltarPanels.luau`, `RuneCatalog.luau`, `RunesViewCards.luau`.
- Cards, directories, and menus under `src/client/UI` — `BoardViews.luau`, `Components/UpgradeCard.luau`, `Navigation.luau`, `StatsView.luau`, `UpgradeEffectText.luau`, `WayfindingBoard.luau`.
- Skill trees under `src/client/UI` — `SkillTreeArtwork.luau`, `SkillTreeCamera.luau`, `SkillTreeGraph.luau`, `SkillTreeOverlay.luau`, `SkillTreeView.luau`, `TreeTile.luau`, `TreeTooltip.luau`.
- HUD and prestige under `src/client/UI` — `AchievementsBoard.luau`, `HudStatus.luau`, `Kit/Buttons.luau`, `Kit/Glyphs.luau`, `Milestone.luau`, `PrestigeView.luau`, `RebirthView.luau`, `Theme.luau`.
- Shared math and tests — `src/shared/RuneFormulas.luau`, `src/shared/Util/ProgressFraction.luau`, `tests/SkillTreeCamera.spec.luau`, `tests/UiProgress.spec.luau`.
