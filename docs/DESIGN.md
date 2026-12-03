# Essence Incremental — Game Design

All balance numbers live in `src/shared/Config/`. This document is the *why* and the *look*;
Config is the *how much*. If they disagree, Config wins and this doc gets fixed.

## Pitch

A dark, monochrome world (black stone, white crystal trees, grey ruins, fog) where the only
strong colour comes from **essence, auras, runes and the aurora sky**. You collect glowing
essence flames on a field, pour them into upgrades, **Ascend** to turn your essence a new
colour, open **Runes**, harvest **Energy**, roll **Titles** that wrap you in huge auras, and
eventually **Transcend**. The world opens zone by zone as you progress. Every action should
feel loud: particles, glows, screen flashes, floating numbers.

## Core loop

1. **Collect essence.** Essence flames spawn on the **field** you are standing on (up to the
   field capacity). Walk near them (collect range ring around your feet) and they fly into you:
   `+value` floats up, the counter ticks. Value = base × all multipliers × field multiplier ×
   essence-tier multiplier.
2. **Essence Upgrades** (board next to the field): Essence Value, Spawn Rate, Essence Bulk
   (more per spawn), Field Capacity, Collect Range, Swiftness. Buy 1 / Buy Max.
3. **Ascend** (altar in the Pale Hollow) once you have enough essence this run. Resets
   essence and Essence Upgrades; gives **Ascension Shards** and +1 Ascension. Ascension count
   sets the **essence tier**: White → Green → Blue → Purple → Red → Gold → Celestial pink →
   Void cyan → Prismatic rainbow. Each tier looks different and is worth much more.
4. **Ascension Upgrades** (shards, kept through Ascension): essence multiplier, shard yield,
   Essence Magnet (auto-collect), keep spawn upgrades, wider reach, rune haste.
5. **Zones unlock** with currency at glowing gates (barrier + floating cost sign).
6. **Transcend** (tier above Ascension, in the Rift): needs 10 Ascensions + lots of essence.
   Resets essence, shards, Ascensions, Essence/Ascension/Energy upgrades and energy. Gives
   **Aether** for permanent **Transcendence Upgrades** (keep Essence Upgrades on Ascend,
   big multipliers, auto-ascend). Runes, titles, zones and rune upgrades are never reset.

## Currencies

| Id | Name | From | Colour |
|---|---|---|---|
| essence | Essence | collecting on fields | current essence-tier colour |
| shards | Ascension Shards | Ascending | sky blue |
| energy | Energy | standing on the Storm Spire pad | electric yellow |
| runeDust | Rune Dust | every rune opened | teal |
| aether | Aether | Transcending | magenta / violet |

## Zones (progression path)

| Zone | Unlock | Contents |
|---|---|---|
| The Pale Hollow (spawn) | free | Pale Field, Essence Upgrades, Ascension altar + Ascension Upgrades |
| Rune Sanctum | essence | Rune altar circle (stand inside to open runes), Rune Upgrades, rune index + milestones board |
| Aura Shrine | essence | Title rolling (also usable from the Titles menu once unlocked), aura display pedestals |
| Storm Spire | shards | Energy pad (stand on it), Energy Upgrades |
| Twilight Field | essence | second field, ×25 essence |
| The Rift | essence + 10 Ascensions | Transcend altar, Transcendence Upgrades |
| Astral Field | aether | third field floating in the sky, ×10,000 essence |

Locked zones are blocked by a translucent, animated barrier with the price floating above it.
A zone you cannot afford yet still shows through the barrier, so players see what is next.

## Runes (Rune Sanctum)

Stand inside the altar circle: runes open automatically, `runesPerSecond = runeBulk / runeInterval`.
Each open rolls one rune by rarity (luck-boosted; rarest checked first), adds to that rune's
count and gives Rune Dust. Every rune boosts one stat, growing with the square root of its
count. Milestones on total runes opened give extra rune luck/bulk. The Runes menu shows each
rune, its chance, count and current boost; undiscovered runes show as `???`.

## Titles (Aura Shrine)

Free rolls on a cooldown, with an Auto Roll toggle. Each title has a 1-in-N chance (luck
divides N). Rolling plays a slot-reel of title names; rare results (1/1000+) trigger a
full-screen cinematic flash in the title's colours. You equip one title: it shows above your
head with a gradient name and wraps your character in that title's aura. Auras are the
showpiece: the rarer the title, the bigger the effect (rings, swirling particles, beams,
lights, ground decals). Everyone sees everyone's auras (with a setting to hide others').

## Look and feel

- **Palette:** world in black, charcoal, slate grey and bone white. Accent colour only from
  gameplay: essence tier colour, aurora (green, teal, violet, pink), gate barriers, auras.
- **Sky:** permanent night, dense stars, a big moon, slow-moving aurora ribbons overhead.
  Fog and atmosphere in deep blue-violet. Bloom + slight colour grading so neon glows.
- **Each zone has its own accent:** Pale Hollow = white/silver, Rune Sanctum = teal runes,
  Aura Shrine = pink/violet, Storm Spire = electric yellow lightning, Twilight Field = dusk
  orange/purple, Rift = magenta void cracks, Astral Field = starfield cyan.
- **GUI:** bold italic display font, chunky pills with gradients and strokes, left column of
  currencies with icons, top progress bar to next Ascension with the essence tier name, bottom
  row of big square menu buttons (Upgrades, Runes, Titles, Stats, Settings). Every number tweens;
  every purchase pops; every unlock gets a toast.
- **Performance:** effects scale down with distance and with the Reduced Effects setting.
