# Phase 14 Rebirth Studio checklist

Use a fresh Studio profile for the balance checks. The existing Studio-only, allow-listed `/give` command adds to the wallet and the earned Essence totals. Keep Auto Ascend off while checking Rebirth.

## Board and menu

- [ ] From Pale Hollow spawn, walk along the west edge of the Essence field. Confirm the mint Rebirth board faces the field near the Essence Upgrades board, uses the baked frame, and has clear walking space in front.
- [ ] On desktop and phone, confirm the board button and menu both show the carried Essence, requirement, and current and next Essence multipliers. Stream away and return to the board. Confirm the view uses the latest state.
- [ ] On a fresh profile, the first Rebirth costs 1M carried Essence and shows an x1 to x2.5 multiplier preview. The first Ascension still requires 100M earned Essence.
- [ ] On a fresh wallet with no pending pickups, run `/give essence 999999` and confirm the button is disabled. Run `/give essence 1` and confirm it enables at the threshold. If the profile already has Essence, adjust the grant to match the displayed balance.

## Reset and rewards

- [ ] Buy an Essence upgrade and an upgrade from a different board. Keep some Shards or other currency in the wallet. Record the Essence already earned toward Ascension, then bring carried Essence back to 1M or above.
- [ ] Press Rebirth on the board. The Essence wallet and Essence upgrade levels reset. The other currency, other upgrade, rune and title collections, zone unlocks, and Ascension progress stay in place. Existing personal Essence drops and the combo clear.
- [ ] Confirm the server plays one **REBORN** reveal, shows x2.5 Essence until Ascension, and raises the next requirement to 5M. Compare the value of pickups at the same tier, field, combo, and upgrade levels.
- [ ] Confirm the Rebirths achievement reaches level 1, and the player list and global Most Rebirths board show one lifetime Rebirth after the global board refresh.
- [ ] Repeat from the menu at 5M and confirm a 25M next requirement and x4 multiplier. Try rapid taps and confirm a single reward and reveal for the same balance.
- [ ] Repeat with Screen Shake off and with Reduced Effects on. The confirmation stays readable and camera motion follows those settings.

## Ascension and persistence

- [ ] With active Rebirths, reach the Ascension requirement and Ascend. The next Rebirth costs 1M and its active multiplier returns to x1. The lifetime count and achievement levels persist. Repeat via Auto Ascend if that upgrade is available.
- [ ] With active Rebirths and the Rift unlocked, Transcend through the normal button. It clears active Rebirths and retains lifetime Rebirths. The paid Skip Ascension reset is covered by the Lune spec.
- [ ] In a disposable published Studio testing place with DataStore access, Rebirth, leave, and rejoin. Confirm both counts, the next requirement, the reset balances and upgrades, and unrelated progress agree with the previous session. Check both an autosaved session and a normal leave before the autosave interval.
- [ ] In a two-client Studio test, let one player Rebirth. Only that player sees the reveal, shake, wallet reset, and local achievement progression. Both players see the updated lifetime player-list stat.
