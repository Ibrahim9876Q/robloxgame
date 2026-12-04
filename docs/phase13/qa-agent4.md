# Phase 13 Studio QA for agent 4

Run as the Studio/VFX owner on a disposable profile. Start a local server with two clients, wait for both profiles to load, then select the **server** command bar. The dev bindable targets the first player. Open chat on both clients for the announcement checks.

```luau
local dev = game:GetService("ServerStorage"):WaitForChild("DevCommand")
print(dev:Invoke("titleRoll", "primordial"))
```

Repeat with these IDs individually. Wait for the reveal to clear between samples.

| ID | Base odds shown | Build-up with full effects |
| --- | ---: | ---: |
| `primordial` | 1 in 10M | 2.6 s |
| `nebula_sovereign` | 1 in 25M | 2.8 s |
| `starfall_oracle` | 1 in 50M | 3.0 s |
| `event_horizon` | 1 in 100M | 3.2 s |
| `quasar_heart` | 1 in 250M | 3.5 s |
| `chrono_rift` | 1 in 500M | 3.7 s |
| `genesis` | 1 in 1B | 3.9 s |
| `the_absolute` | 1 in 10B | 4.5 s |

## Reveal and settings

- [ ] Compare Primordial, Event Horizon, and The Absolute on manual rolls. Watch the stars converge, ease into the pause, then burst outward. The color flood follows the title palette. The hold, shake, and field-of-view punch grow with base odds. The camera returns to its previous field of view and regular movement.
- [ ] Run `titleRoll` again for one owned title. The duplicate keeps its odds and reveal. The NEW label appears only on the first award.
- [ ] Run `dev:Invoke("titleRoll", "the_absolute", true)` on the server. Automatic rolls get the same presentation. Tap **Continue** to dismiss after the title lands, then repeat and let it close by itself.
- [ ] Enable **Reduced Effects** and force Genesis. A stationary card shows the title and odds with a short build-up. The color flood, orbit motion, and scale pop are absent. Toggle Reduced Effects on from the server during a full The Absolute build using `dev:Invoke("setting", "reducedEffects", true)`. The current backdrop should clear and the reveal should finish on the calm card.
- [ ] Run The Absolute with screen shake off, then at 0%, 50%, and 100%. Off and 0% leave the camera still. 50% is visibly gentler. Reduced Effects softens the camera further when shake stays enabled.
- [ ] Force a common title and `celestial_crown`. Check that the ordinary reel and legacy rare reveal still work at their original pace. Check **Continue**, banner and odds readability in portrait phone, small landscape and desktop layouts.
- [ ] Force `celestial_crown` followed immediately by `primordial`. Primordial's build-up should remain visible from the start, even as the Celestial Crown legacy card closes.

## Two-client announcement

- [ ] Force `celestial_crown`, then `the_absolute`. The observing client gets the banner and one chat line per roll immediately. The roller gets one banner and one chat line at the personal reveal. Match the name, title and base odds. The observer's camera stays still and normal controls work.
- [ ] Force `eclipse` (400K). Check the ordinary rare toast and the absence of a title announcement. With Reduced Effects on, the announcement banner appears and closes without motion.
- [ ] Stress automatic presentation with the server snippet below. The Absolute follows the active Primordial without a long replay of queued repeats. Check that both clients see the applicable chat lines, owned counts include all awards, and presentation returns to idle once the queue drains.

```luau
local dev = game:GetService("ServerStorage"):WaitForChild("DevCommand")
for _ = 1, 5 do
	print(dev:Invoke("titleRoll", "primordial", true))
	task.wait(0.24)
end
print(dev:Invoke("titleRoll", "the_absolute", true))
```

## Titles menu and shrine board

- [ ] Before granting the new band, open the Titles menu. All seven new rows are at the top in descending rarity. Each has a dark silhouette, visible base odds, and a disabled equip control. The index denominator is 22.
- [ ] On a profile missing the new titles, use `dev:Invoke("titlerank", 15)` and look at the Aura Shrine Rarities board. The next slot shows the Nebula Sovereign silhouette and 1 in 25M. Force each successive title and confirm the current card resolves to its name, odds and multiplier while the next card previews the following locked title. At rank 22 the board displays **Highest rank reached**.
- [ ] Check that an owned row lights up and shows the name, count, and Essence multiplier. Equip and unequip it in the original slot. If a second slot is available, verify the slot selector and equip states. First discovery moves the index numerator by one, and duplicates leave it unchanged.
- [ ] Respawn during a cinematic, then repeat the roll after the respawn. Check Server and Client Output for errors. After the last reveal, inspect PlayerGui for lingering `UltraRareBackdrop` instances and check that input and the camera work normally.
