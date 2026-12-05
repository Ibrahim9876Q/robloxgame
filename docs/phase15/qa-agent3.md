# Phase 15 prestige pacing and Studio checklist

## Balance

Rebirth calculates the largest affordable batch from carried Essence. The first 100 in an Ascension cost 1M each. Starting at the 101st, the individual price adds 1,000 Essence times the square of the number above 100. Starting at the 100,001st, the price also adds a surcharge beginning at 1T Essence and growing by a factor of 1.00003 per Rebirth. The batch sums the individual prices. Each Rebirth grants one base point, with point modifiers applied to the full batch before rounding down.

| Rebirths in one batch from zero | Minimum starting wallet |
| ---: | ---: |
| 1 | 1M |
| 100 | 100M |
| 101 | 101,001,000 |
| 1,000 | 244.41B |
| 10,000 | 323.49T |
| 100,000 | 332.34Qd |
| 1,000,000 | 1.77e28 |
| 2,000,000 | 1.89e41 |

Ascension 1 still requires 100M earned Essence. Every Ascension adds 1.5 to the lifetime Essence multiplier, which is applied alongside the tier and upgrade bonuses. Rebirth Infusion starts at one point so the first Rebirth can immediately buy a permanent x1.45 Essence upgrade. Infusion and Point Yield prices grow by x2.3 and x2.25 per level to spread purchases across larger batches.

The Lune simulation used 12 seeds, active field collection, rune visits, and the updated floor activities. It takes starter Rebirths around 1, 10 and 40 total, then banks one batch at each Ascension threshold. Times are elapsed from a fresh profile. The seed 1 run crosses a million per batch around Ascension 9.

| Milestone | Median minutes | Range |
| --- | ---: | ---: |
| First Rebirth | 1.88 | 1.83–1.88 |
| Ascension 1 and first permanent prestige boost | 6.88 | 6.55–7.02 |
| Ascension 2 and Twilight Field | 8.35 | 8.07–8.58 |
| Ascension 3 | 9.71 | 9.40–9.93 |
| Ascension 5 and Lunar Crater | 13.61 | 13.02–13.82 |
| Ascension 10 and the Rift | 18.93 | 17.72–19.38 |
| Transcendence 1 and Floor 3 access | 18.95 | 17.73–19.40 |
| Transcendence 2 | 23.25 | 22.07–23.63 |
| Transcendence 3 | 26.28 | 24.97–26.57 |

Reproduce with `lune run tests/sim/Progression.luau 1 12`.

## Studio

Use a disposable test profile and the existing Studio-only dev chat. Keep Auto Ascend off at the start and stand away from stray pickups when setting exact wallet amounts.

- [ ] On a fresh profile, `/give essence 999999` keeps Rebirth disabled. `/give essence 1` enables a preview of one and a one-point reward. Cancel once, then confirm. Check one reveal, one lifetime Rebirth, the empty wallet, and retained earned Ascension progress.
- [ ] On a second fresh profile, `/give essence 100M` previews exactly 100 Rebirths and 100 points at base modifiers. Confirm and verify the next individual price is 1,001,000. Confirm again after the reset and verify that the counts and points only moved once.
- [ ] At the repurposed Rebirth Upgrades board, buy Rebirth Infusion with Buy 1 and Essence Magnet with Max. Check server-confirmed level and point balance changes. Buy another Essence upgrade, then Rebirth again. Compare the reset Essence levels, retained point wallet and upgrades, and continued Ascension progress in the world board and menu.
- [ ] At 100M Essence earned this Ascension, check the x1 → x2.5 preview. Ascend once. The active Rebirth count returns to zero, the next individual Rebirth costs 1M, and the next Ascension preview reads x2.5 → x4. Compare a pickup at the same field, combo and tier after accounting for the tier change. Check that Twilight opens at the second Ascension.
- [ ] Buy Lingering Flow, then Ascend with Spawn Rate, Essence Bulk and Essence Value installed. Verify Spawn Rate and Bulk survive and Essence Value resets. Repeat after buying the Aether retention upgrade and enabling Auto Ascend. Verify the full Essence board and the Rebirth board persist across that Ascension.
- [ ] Try `/give essence 2e28` on a fresh profile. The quoted batch exceeds one million. Confirm it once and compare the result with the preview, personal stats, and the lifetime Rebirth count in the player list and global leaderboard after refresh.
- [ ] At the Rift, Transcend with active Rebirths, Rebirth Points and upgrades, at least one Essence and Energy upgrade, and a known lifetime Ascension boost. Confirm the Essence and Energy layers and the active prestige counts reset. The point wallet, Rebirth upgrades, lifetime totals and lifetime Ascension boost carry forward.
- [ ] In a two-client Studio test, confirm one player can Rebirth and buy upgrades while the other player's progression and notices stay independent. Check the lifetime Rebirths player-list value from both clients.
- [ ] In an isolated test namespace with a v7 fixture, start with 23.5 Shards, three active and eight lifetime Rebirths, two Ascensions, Twilight unlocked, and owned Ascension upgrades. Load and confirm 26.5 Rebirth Points, identical levels, and preserved counts, unlocks, receipt records and Star Tokens. Rejoin after autosave and again after a normal leave. Confirm the migration credit was applied once and subsequent progress survived.
- [ ] In the integrated shop test, redeem Skip Ascension through each configured payment route on an eligible test profile. Verify normal Ascension resets and one multiplier step, including from below the earned threshold. Replay the same Robux receipt in the test harness and verify it reports the recorded purchase without another advancement.

## Verification status

- All 31 Lune specs passed, including the bulk purchase, migration, and shop receipt cases.
- Selene and StyLua passed in the shared workspace. The full check passed in an isolated copy using the agreed prestige declarations. The shared type check is pending the lead's update to `src/shared/Types.luau`.
- Studio scenarios are pending Agent 5's integrated playtest.
