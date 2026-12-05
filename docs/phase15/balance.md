# Phase 15 progression balance

The pacing model follows an engaged solo player from a fresh profile. It assumes 70% base manual harvest coverage plus magnet pickups, 60% combo uptime, 20% of time at rune altars, 15% at the energy pad once unlocked, and regular visits to unlocked space activities. Purchases use a six-minute Essence payback window. The model includes rune and title roll variance. It omits paid boosts, offline income, and claimed achievement bonuses. Shrine rolls are modeled concurrently with the other activities while the shrine is unlocked. All times are simulated active play.

## Pacing before and after

Both first-era samples use seeds 1–12. Elapsed times are in minutes. The range and the time from the prior prestige milestone use the individual seed results. All 12 seeds reached the reported milestones. The original report sampled selected Ascensions, indicated by dashes for the other rows.

| Milestone | Before median | After median | After range | After median minutes since previous prestige |
| --- | ---: | ---: | ---: | ---: |
| First Rebirth | 1.88 | 5.23 | 4.58–5.45 | 5.23 |
| First Ascension | 6.88 | 52.77 | 49.47–54.93 | 47.57 |
| Ascension 2 and Floor 2 | 8.35 | 144.05 | 128.00–167.27 | 90.15 |
| Ascension 3 | 9.71 | 252.88 | 221.58–279.45 | 102.36 |
| Ascension 4 | — | 356.75 | 334.52–379.32 | 112.03 |
| Ascension 5 | 13.61 | 493.61 | 468.50–521.23 | 134.04 |
| Ascension 6 | — | 647.57 | 599.05–672.60 | 149.35 |
| Ascension 7 | — | 804.15 | 755.22–827.82 | 156.29 |
| Ascension 8 | — | 1004.91 | 959.40–1062.58 | 205.71 |
| Ascension 9 | — | 1218.74 | 1171.05–1299.35 | 216.68 |
| Ascension 10 | 18.93 | 1479.14 | 1401.55–1526.57 | 229.38 |
| Ascension 11 and first Rift access | 18.93 for Rift access | 1747.99 | 1646.25–1842.93 | 274.62 |
| First Transcendence, Floor 3, and Ancient altar | 18.95 | 2057.75 | 1921.10–2255.52 | 319.23 |
| Lunar Crater and Prime altar | 13.61 | 647.57 | 599.05–672.60 | — |
| Galaxy max level | 19.00 | 2169.50 | 2054.00–2278.00 | — |

The median active player reaches Floor 2 in 2 h 24 min and first Transcendence in 34 h 18 min. Each median prestige interval through the first Transcendence is longer than the preceding one. Rune and title draws can shorten individual intervals, and one seed reached first Rebirth in 4.58 minutes.

Baseline command `lune run tests/sim/Progression 1 12`. Updated first-era command `lune run tests/sim/Progression 1 12 48`, with the 12 seeds run independently in parallel.

## Later Transcendences

The longer replay used seed 1. The baseline column shows the 12-seed elapsed median. At the 180-hour checkpoint, the updated profile was in its third cycle with eight Ascensions. The lower bounds show that the third cycle had already exceeded the second cycle's duration. Individual Ascension intervals can still vary with rune and title rolls.

| Milestone | Before elapsed median | After elapsed, seed 1 | After time since previous Transcendence |
| --- | ---: | ---: | ---: |
| Transcendence 1 | 18.95 min | 33 h 24 min | 33 h 24 min from start |
| Transcendence 2 | 23.25 min | 100 h 28 min | 67 h 04 min |
| Transcendence 3 | 26.28 min | >180 h | >79 h 31 min |

Replay command `lune run tests/sim/Progression 1 1 180 3`. The measurement reused the simulated profile and both RNG states at the first two Transcendences. A replay from the first checkpoint reproduced the second checkpoint byte for byte with the final tuning.

## Curve changes

- Rebirth opens at 22M carried Essence. The flat opening band shrinks from 100 Rebirths to 20, the quadratic coefficient rises from 1,000 to 30,000, and the exponential surcharge starts after 250 Rebirths and grows by 4.5% per Rebirth.
- Ascension starts at 27B earned Essence. The first 11 thresholds are paced individually around field, tier, rune, and tree unlocks. Lifelong Essence bonuses grow with `lifetimeAscensions^0.65`. Beyond the 11th threshold, the requirement grows with `3.2^(extraSteps^1.45)`.
- The Rift opens at 11 Ascensions. The first Transcendence asks for 58 quintillion earned Essence in the following run. The lower face value accounts for the compressed Essence economy and the additional Ascension adds a full progression step. Later thresholds use higher bases to account for retained upgrades and Floor 3 income. Ascension requirements also scale with the current Essence tier to offset higher earnings after tier upgrades. Both prestige thresholds multiply by 13 in each subsequent era.
- Upgrade and tree repeat costs grow faster. Smaller per-level multipliers, Rune and title rewards, and Essence tier and field boosts reduce compounding. Rune and title indexes now add bonuses within each collection. Ten earned stats taper above their configured thresholds, with a stronger taper on stacked Essence in the endgame.
- Floor 2 opens at 2 Ascensions. Lunar Crater and the Prime altar move to 6, Comet Reach moves to 9, and the Celestial altar moves to 4 Transcendences. Galaxy XP is steeper, its Essence bonus per level is halved, and the two Starlight-funded Essence nodes have smaller multipliers.

The balance changes live in `src/shared/Config`, `ProgressionFormulas.luau`, and `Stats.luau`. The client prestige view and server rejection message use the shared requirement exposed by `Formulas.luau`. The Lune simulator and specs cover the revised gates, thresholds, and diminishing returns.
