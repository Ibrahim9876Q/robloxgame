# Phase 15 shop QA

Reference frame: [shop-featured.png](../../build/refs/phase15/figma/shop-featured.png).

All 31 Lune specs passed, including shop receipts, perk persistence, policy lookup, and boost timing. Rojo built the place. Selene and StyLua passed in the workspace, and the full check passed in an isolated copy with the agreed Phase 15 prestige types. The workspace type check still awaits the lead's shared type update. Studio screenshots, device checks, and live Marketplace checkout remain open.

## Studio checklist for agent 5

- [ ] Compare Featured with the reference at 1920 x 1080. Check the pink header, two-segment switch, violet outline and star field, gold active tab, banner, two side deals, and five colored pass cards. Capture Featured in each currency.
- [ ] At portrait phone, landscape phone, tablet, and desktop widths, check the close button, tabs, wallet, and price icons. Scroll to the last item in every tab. Featured should stack on narrow screens. Check touch, mouse, and gamepad selection.
- [ ] Switch currencies in Featured, Game Passes, Boosts, and Progress Skips. Eligible prices should use the same number with a Robux or star-token icon. Token packs and the starter bundle stay priced in Robux. Reopen the window and confirm it keeps the currency preference for the session.
- [ ] With all IDs unset, check that a Robux button reports Coming soon and opens no marketplace dialog. Use a local Studio test profile with Star Tokens to check a successful and an insufficient-funds purchase in Tokens mode. A successful purchase should give feedback after the server returns it.
- [ ] Buy Wide Collect with Tokens. Confirm one deduction, a 50% pickup-range perk, and Owned in both modes. Reopen and rejoin, then rebirth and ascend. The perk should persist and never stack with native pass ownership.
- [ ] Open Skip Ascension with Tokens. Cancel once and confirm no change. Confirm on a second attempt and check that the player gains exactly one Ascension and the normal boost, resets active progress, and keeps Rebirth Points and Rebirth Upgrades.
- [ ] For an eligible profile, open Rune Odds under Luck Surge and 2x Rune Luck before buying. Check the current and boosted per-roll percentages, including 0% for milestone-locked runes. Verify a restricted profile cannot buy either entry with a client purchase request.
- [ ] Buy a timed boost with Tokens and verify its duration, stacking, HUD banner, and expiration. After configuring a test product, verify any remaining Robux boost time pauses across a rejoin. A paid Essence Surge should affect active Essence pickups and leave offline estimates at their normal rate.
- [ ] Verify motion in Featured, on tab changes and button presses, and when the wallet updates. Turn on Reduced Effects mid-animation and check that decorative motion stops. Open and close repeatedly and verify the shop stays responsive.
- [ ] On a private published test place with the owner's test IDs, cancel a native purchase, complete one developer product, and complete one game pass. Confirm the canceled prompt grants nothing, the receipt awards once across retry or rejoin, and a native pass stays Owned. Confirm the Cosmic Starter Bundle grants 2x Essence, Auto Collect, and 500 Star Tokens. Confirm the receipt can finish after the offer is closed to new buyers.

To seed an isolated Studio Play profile with 1,500 Star Tokens, run this from the server Command Bar after the first player has loaded.

```lua
local player = game:GetService("Players"):GetPlayers()[1]
local state = require(game:GetService("ServerScriptService").Server.Systems.StateService)
assert(player and state.get(player), "Wait for the test profile to load")
state.mutate(player, function(profile)
	profile.tokens = 1500
end)
```

## Creator Dashboard setup

The shop is ready for the following IDs in [Config/Shop.luau](../../src/shared/Config/Shop.luau). All IDs are unset. Set global prices to the values below. For items with both payment routes, keep regional pricing and price optimization disabled to preserve the 1:1 displayed price. Keep Luck Surge and 2x Rune Luck purchases in-experience so the eligibility check and odds disclosure precede the prompt. Keep the single-offer starter bundle in-experience so its account claim and optional expiry can be checked.

| Developer product | Catalog key | Robux |
| --- | --- | ---: |
| 100 Star Tokens | tokens100 | 100 |
| 500 Star Tokens | tokens500 | 500 |
| 2,500 Star Tokens | tokens2500 | 2,500 |
| 10,000 Star Tokens | tokens10000 | 10,000 |
| 50,000 Star Tokens | tokens50000 | 50,000 |
| Skip Ascension | skipAscension | 99 |
| Luck Surge, 15 min | luckSurge | 49 |
| Essence Surge, 15 min | essenceSurge | 35 |
| 1h of Essence | instantEssence | 75 |
| 4h of Essence | essenceCache | 229 |
| Cosmic Starter Bundle | cosmicStarter | 399 |

| Game pass | Catalog key | Robux or Star Tokens |
| --- | --- | ---: |
| 2x Essence | doubleEssence | 199 |
| 2x Rune Luck | doubleRuneLuck | 249 |
| Fast Runes | fastRunes | 199 |
| Auto Collect | autoCollect | 149 |
| +1 Rune Clone | runeClone | 349 |
| VIP | vip | 399 |
| Extra Title Slot | extraTitleSlot | 249 |
| 2x Stardust | doubleStardust | 199 |
| Wide Collect | wideCollect | 129 |

Use the retained in-game prices and perks for existing items. The Figma mock uses example prices, perks, and sale copy. The bundle shows the sum of its three current individual prices when the player owns neither perk. Set its UTC Unix expiry in Config if the owner schedules a limited run. The default badge reads One Per Player. The shop uses Roblox's built-in Robux image and code-built token and shop art. No image uploads are needed.

[Roblox developer products](https://create.roblox.com/docs/production/monetization/developer-products) and [Roblox passes](https://create.roblox.com/docs/production/monetization/passes) describe the two Marketplace flows. [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing) and [paid random item guidelines](https://create.roblox.com/docs/production/monetization/paid-random-items) cover price variation and Rune Luck disclosure.

## Files changed

- Client UI in `src/client/UI` uses `ShopView`, `ShopChrome`, `ShopCatalog`, `ShopFeatured`, `ShopCards`, `ShopArt`, and `ShopDialogs`.
- Server changes are in `ShopService`, `ShopPasses`, `ShopEligibility`, and the shop perk and timer blocks of `StateService`.
- Shared changes are in `Config/Shop.luau` and `Effects/ShopPurchaseBurst.luau`.
- Verification and handoff are in `tests/Shop.spec.luau`, `tests/ShopSafety.spec.luau`, `docs/phase15/notes.md`, and this checklist.
