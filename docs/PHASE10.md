# Phase 10 — Port the UI of the user's previous game

The user: "copy the UI 1:1, perfectly the same, it's the UI of my previous game and it had
really good player feedback; incorporate it into this one with the elements of my game added
(change gamepass names and things like that)." This is the user's own design, so match it as
exactly as possible: layout, proportions, colours, gradients, strokes, fonts, spacing, icon
style and animations. Only names, currencies, numbers and products change to Essence
Incremental's.

References (local, not committed): `build/refs/phase10/*.png`, full-resolution close-ups taken
from the user's 2560x1420 capture (`build/refs/phase9/user-capture.mp4`; more frames in
`build/refs/phase9/capture-*.png` and `05-hud-style-ref.webp`). **Study every image at full size
before writing code, and compare your result side by side with the reference in Studio.**

## Visual language (applies to everything)

- **Font:** Montserrat, heavy/black weight, *italic*, for every title, number and label
  (`Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy,
  Enum.FontStyle.Italic)`; Bold for small lines). Text has a dark `UIStroke` (black, 1.5-3 px,
  ~0.2 transparency) and most coloured text uses a vertical `UIGradient` (lighter top → richer
  bottom).
- **Panels:** near-black translucent fill (RGB ~12,10,14 at 0.25-0.35 transparency), a thin
  1-2 px border in the panel's accent (gold/brown for menus, the currency colour for pills),
  square-ish corners (CornerRadius 2-4 px), inner padding.
- **Header bars** (menus): a wide slanted bar with a diagonal stripe pattern and a strong
  gradient in the menu's colour (Shop pink/magenta, Runes sky blue, Stats gold/yellow, Tree
  purple), a white icon with black stroke + the title in huge white italic with black stroke on
  the left, a small white 4-point sparkle at the right end, and a separate square **red close
  button** with a white X (dark red border) at the far right.
- **Ornate dividers:** thin horizontal lines with small diamonds in the middle and ends
  (see stats, runes, skill tree, altar panels).
- **Motion:** menus pop in (scale 0.9 → 1 with a slight overshoot, 0.18 s) and fade; buttons
  scale on hover (1.05) and press (0.92) with a quick spring; numbers count up; the selected
  bottom button gets a white outline and lifts slightly; toasts slide in from the right.

## Elements and our mapping

1. **Currency stack** (`01-hud-currency-stack.png`): left edge, vertically centred, one pill per
   currency, ~200 x 42 px at 1080p, 4 px gap. Each pill: dark translucent fill, 2 px border in
   the currency's colour, text "Name: value" left-aligned in that colour (gradient, black
   stroke), and the currency's icon faded (~0.5 transparency) on the right. Long names use a
   smaller size ("Prestige Points" style). The FIRST pill has a square "+" button attached on
   its right (opens the Shop) and a small white line under it: "+X in Ns" (gain over the last N
   seconds). Order and names (ours): Essence (+ button), Ascension Shards, Rune Dust, Energy,
   Aether, Stardust, Moonstone, Nebula Gas, Comet Shards, Solar Flux, Void Matter, Starlight,
   Quasar Cores. Show every currency the player has unlocked (non-zero or zone unlocked).
2. **Top progress** (`02-hud-top-progress.png`, `05-hud-style-ref.webp`): centred at the top, no
   panel: line 1 "Progress to Ascension N: 52.53%" in orange-gold gradient italic; line 2
   "current/needed Essence" in white; under it the combo: "COMBO: x4.79k" in white and the rank
   letter ("C+", gradient gold) above a thin rainbow progress bar (green → orange) in a dark
   capsule.
3. **Bottom menu buttons** (`03-hud-menu-buttons.png`): a centred row of square buttons (~88 px),
   each a vivid diagonal gradient with a faint diagonal stripe texture and a dark 2 px border,
   a big white icon with thick black outline, and a white heavy-italic label with black stroke
   at the bottom. Colours: SHOP magenta-pink, RUNES sky blue, then ours in the same style:
   TITLES (orange, like INV), STATS (yellow), TREE (purple, diamond icon), CLASSES (crimson),
   TELEPORT (teal), SETT (silver-teal, gear). Selected = white outline + lift.
4. **Menu window** (`04-11`): header bar as described; body a dark brown-black panel with a thin
   gold/brown border, contents inset. Close with the red X or the same bottom button.
5. **Shop** (`04-shop-left`, `05-shop-right`): top strip with an info line on the left
   (small italic white) and, on the right, our premium balance "138 ⭐" with an orange "+"
   button and a line "+1 EVERY 8M0S". Section header "TOKENS" (white heavy caps, centred). A
   3-column grid of product cards: dark-olive gradient fill, thin gold border, a big glossy
   circular coin icon (orange ring, star inside; bigger packs add small coins behind it), the
   amount "+100 Tokens" in orange-gold italic, and a green glossy buy button with the Robux icon
   and price. Our products (names ours, prices placeholders the user edits in Config):
   - Developer products: **Star Tokens** packs (+100, +500, +2,500, +10,000, +50,000), a
     "Skip Ascension" product, "Luck Surge (15 min)".
   - Game passes: **2x Essence**, **2x Rune Luck**, **Fast Runes**, **Auto Collect**,
     **+1 Rune Clone**, **VIP** (title + chat tag), **Extra Title Slot**.
   - Star Tokens are earned slowly in-game too ("+1 EVERY 8M0S") and spent in a token section
     on boosts. Product/pass ids are `nil` in `Config/Shop.luau` until the user creates them on
     the Creator Dashboard; a card with a nil id shows the price greyed and says "Soon" on click.
6. **Runes menu** (`06-09`): tabs row of big gradient pill buttons (STARTER blue, ADVANCED
   red, PRIME green, ANCIENT gold, CELESTIAL purple) with white heavy-italic labels and black
   stroke; under them a small italic subtitle "Starter Rune" between ornate dividers; then a
   horizontal scroller of tall cards (~210 x 300): dark fill tinted by rarity, 2 px rarity-colour
   border, the rune NAME in rarity colour (heavy italic caps), "[ Basic ]" in grey, the count
   in big white, an ornate divider, the boost lines in caps italic, each in its stat's colour,
   ending "[MAX]" when capped, a huge faint rune glyph watermark in the middle, and the chance
   at the bottom in big white ("10%", "1/2.86k").
7. **Stats menu** (`10-11`): left profile column (display name, @username, avatar headshot in a
   bordered frame, "JOINED yyyy-mm-dd" in teal, divider, then coloured stat lines: rune luck
   green, rune bulk pink, rune speed teal, rune clone red, eternal/title luck white, RPS blue).
   Right: a 3x2 grid of gradient tiles (title + value): RUNES OPENED (purple), RUNES (NO BULK)
   (purple), ESSENCE COLLECTED (blue), ROBUX SPENT (gold), TIME PLAYED (green), ASCENSIONS
   (pink). Divider, then a scroll list of currency multiplier rows ("ESSENCE x337.72k" + a red
   PIN/UNPIN button) that pin/unpin currencies on the HUD stack.
8. **Skill tree screen** (`12-13`): full-screen dark overlay with a faint hex pattern; title
   "SKILL TREE" in white with a purple ornate divider; "You have 4.56M Gems" → ours "You have
   N Stardust" (the tree's main currency) with the currency name in its colour; hexagon nodes
   (~64 px) with a dark fill, coloured glowing border, a centred icon, "x/y" under it, or "MAX"
   in white bold over a dimmed icon when maxed; nodes packed in a honeycomb branching from the
   top; hover shows a tooltip card; click buys; a red "EXIT" button bottom-left. Opened by the
   TREE button (tabs for each island tree; locked trees show their requirement) and by walking
   into each island's tree **portal** (`19-world-upgrade-tree-portal.png`: a ring portal with
   stairs, swirling vortex, "UPGRADE TREE" floating title). The physical tile plazas stay as
   they are.
9. **Altar panels** (`14-15`): stats panel = dark translucent box, thin border: "1.61T RPS"
   large teal gradient; lines "x618.25K RUNE LUCK" (green), "+193.59M RUNE BULK" (pink),
   "x8.33K RUNE SPEED" (red), "+4 RUNE CLONE" (blue), "50/s TICK SPEED" (gold); a second box:
   "411.01T OPENED" (gold), "OPENED FOR:" (white small) "58M 51S" (green), "7/13 DISCOVERED"
   (blue). Milestones panel: "MILESTONES" gold header, rows of dark boxes with a small white
   "5M OPENS", a big coloured line ("UNLOCKS ANCIENT RUNE" yellow, "+1 RUNE CLONE" orange, green
   for rune unlocks), tiny "TO THIS RUNE ONLY". A floating list above the altar shows every
   rune of that altar with its chance, each in its rarity colour ("GROWTH | 95%").
10. **Rune gain feed** (`16-rune-gain-feed.png`): bottom-right, right-aligned stack of lines
    "+75.84M CELESTIAL" in the rune's colour, heavy italic with black stroke, newest at the
    bottom, ~7 lines, fading.
11. **Info walls** (`17-18`): huge angled text walls beside each mechanic: a big gradient title
    ("RUNES" in blue) and many lines of white heavy-italic text with coloured keywords, written
    like a guide. Our text from `UI/InfoText.luau`, rewritten in that voice.
12. **Achievements board** (`20-achievements-board.png`): "ACHIEVEMENTS" header in pink/purple,
    a row of cards: icon, name ("ESSENCE COLLECTED"), task line ("Collect 26.76M Essence"),
    "LEVEL 9/999", reward line ("x1.4 Rune Bulk"), green progress bar. New system: levelled
    achievements for essence collected, runes opened, ascensions, titles rolled, stars collected;
    each level gives a small permanent multiplier.
13. **Event banner + combo boosts** (`05-hud-style-ref.webp`): a gold gradient strip along the
    very top edge with an event pill next to the Roblox top bar ("x2 Rune Luck & x3 Essence
    event active"), and on the right side a "COMBO BOOSTS" list (title, "1m 12s TIME LEFT",
    then coloured multiplier lines) while a combo boost is active.
14. **Rarities board** (`21-rarities-board.webp`): the CURRENT → NEXT board above the title pad
    in the same panel style (two cards with gold border, white arrow between, title "RARITIES"
    in teal gradient), and the luck/speed/bulk lines under it.

## Shared UI kit (agent 4 builds first; everyone uses it)

`src/client/UI/Kit/` with these functions (exact names; other agents code against them while
agent 4 writes them):
```lua
Kit.font(weight: ("Heavy" | "Bold")?): Font                    -- Montserrat italic
Kit.text(parent, text, props: { size: UDim2, position: UDim2, colors: { Color3 }?, stroke: number?, textSize: number?, align: Enum.TextXAlignment? }): TextLabel
Kit.panel(parent, props: { size: UDim2, position: UDim2, border: Color3?, fill: Color3? }): Frame
Kit.divider(parent, props: { width: UDim, position: UDim2, color: Color3? }): Frame  -- ornate diamonds
Kit.window(name: string, props: { title: string, icon: string, color: Color3, size: UDim2 }): { root: Frame, body: Frame, open: () -> (), close: () -> (), onClosed: Signal }
Kit.bigButton(parent, props: { label: string, icon: string, color: Color3, size: UDim2, position: UDim2, onClick: () -> () }): GuiButton   -- the bottom-bar style
Kit.tab(parent, props: { label: string, color: Color3, onClick: () -> () }): GuiButton                  -- runes tab style
Kit.buyButton(parent, props: { price: string, robux: boolean, onClick: () -> () }): GuiButton           -- green glossy
Kit.closeButton(parent, onClick: () -> ()): GuiButton                                                   -- red square X
Kit.hex(parent, props: { icon: string, color: Color3, label: string, maxed: boolean, size: number }): GuiButton
Kit.icon(name: string): string | ((parent: Instance) -> Instance)  -- every currency/menu/stat icon
Kit.colors: { [string]: Color3 }   -- palette incl. every currency, stat and rarity colour
```

## Ownership (phase 10)

| Agent | Owns |
|---|---|
| 4 GUI (high) | `UI/Kit/**`, `UI/Theme`, HUD (currency stack, top progress + combo, bottom buttons, event banner, combo-boost list, gain feed), `MenuController`, Titles/Classes/Teleport/Settings menus restyled, `NotifyController` toasts |
| 2 gameplay (high) | Runes menu (`UI/RunesView*`), altar world panels + floating rune list (`UI/AltarPanel*`, `UI/WorldPanels` altar parts), Rarities board view |
| 1 economy (xhigh) | **new** `Config/Shop.luau` (products/passes, nil ids), `Systems/ShopService.luau` (ProcessReceipt idempotent: record PurchaseId in the profile before returning PurchaseGranted; game pass ownership checks with caching; Star Tokens earned over time), schema 3→4 migration (`tokens`, `purchases`, `achievements`, `pinnedCurrencies`), achievements config + server logic, Stats/Formulas for passes and achievement multipliers, `UI/ShopView.luau` |
| 3 world (high) | `UI/SkillTreeView.luau` (hex screen) + its world tree portals (World/**), `UI/StatsView.luau` |
| 5 VFX (high, resumes when its usage resets) | Info walls (`UI/InfoText.luau` voice + world wall rendering), Achievements board view, button/menu VFX polish (shine sweeps, sparkles on headers), and the side-by-side Studio comparison screenshots of every element vs its reference |

Lead-owned: `Types.luau`, `Net.luau` (new names: `ShopPurchase(productKey)`, `PinCurrency(id,
pinned)`, `AchievementsChanged`), `Config/init`.

## Done means
Every element above exists, matches its reference side by side, works at 1080p desktop and
phone (scale-based, `UIAspectRatioConstraint`), stays inside the phase 9 performance budget,
and `scripts/check.ps1` passes.
