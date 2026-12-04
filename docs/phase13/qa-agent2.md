# Phase 13 Studio checklist — agent 2

Run this in an offline build with one Studio server and two clients. The Studio-only server bindable targets the first connected player. Wait for both clients to load before running it. Use the server context for these commands so they reach the running systems.

## Catalog and first discovery

- [ ] From the first client, unlock the shrine with `/unlockall`, turn off Auto Roll, and move away from the shrine pad. Open Titles on each client. Confirm the seven new locked rows show odds from 1 in 25M through 1 in 10B and the Rarities board keeps the existing 15 ranks in order.
- [ ] Force a regular rare and then a Celestial Crown with the server bindable. Eclipse Sovereign shows the existing rare toast. Celestial Crown sends the dedicated announcement on both clients with the roller's display name, title, and 1 in 1.5M. The roller sees the announcement at their reveal. Submit each line separately and let the first reveal finish before the second call.

  ```lua
  print(game:GetService("ServerStorage").DevCommand:Invoke("titleRoll", "eclipse"))
  print(game:GetService("ServerStorage").DevCommand:Invoke("titleRoll", "celestial_crown"))
  ```

- [ ] Force Primordial Essence. It shows 1 in 10M, grants one copy, equips when it beats the current primary, and leaves Beyond Primordial locked.
- [ ] Force Nebula Sovereign. Verify one successful roll and new collection entry, primary auto-equip, a distinct reveal, and the Beyond Primordial achievement. The board should show it unlocked with ×1.15 Essence. Run the same ID again. The count increases, the achievement stays at one, and both clients receive the announcement for the repeat.

  ```lua
  print(game:GetService("ServerStorage").DevCommand:Invoke("titleRoll", "primordial"))
  print(game:GetService("ServerStorage").DevCommand:Invoke("titleRoll", "nebula_sovereign"))
  ```

## Top end, multiplayer, and accessibility

- [ ] Exercise each remaining forced result with `titleRoll`, one at a time. Check the odds at Starfall Oracle (50M), Event Horizon (100M), Quasar Heart (250M), Chrono Rift (500M), Genesis (1B), and The Absolute (10B). Compare the timing and shake ramp from Primordial to The Absolute at desktop and phone sizes.
- [ ] Pass `"titleRoll", "the_absolute", true` to `DevCommand:Invoke` for the automatic path. The second client receives one server announcement and keeps control throughout. On the roller, the result reveals with its server-provided odds and the chat line appears once.
- [ ] After unlocking Primordial, simulate repeated automatic Primordial rolls about 3 seconds apart, then force Genesis or The Absolute between repeats. The rarer discovery reaches the reel promptly and its broadcast survives the repeat traffic.
- [ ] Repeat an upper-band reveal with Reduced Effects enabled, then with Screen Shake disabled and Reduced Effects off. Check the contents remain legible in both cases, camera motion respects the shake setting, and motion stops when the reveal clears.
- [ ] Pass `"title", "the_absolute"` to `DevCommand:Invoke` on a fresh test profile for direct equip and aura inspection. Verify the collection and rank update without a roll reveal or a server announcement. Then pass `"titleRoll", "missing_title"` and `"titleRoll", "the_absolute", "true"` in separate calls. Both should return errors and leave counts unchanged.
- [ ] On a fresh profile, try an ordinary shrine roll before and after unlocking the shrine. After unlocking, confirm the normal roll increments the lifetime roll count and a second attempt within the cooldown grants no additional roll.
- [ ] After accumulating duplicates, select Genesis while The Absolute remains the best rarity rank. Reconnect with the same test identity to the same Studio server if the test harness supports a reconnect. Check counts, equipped title, rank 22, shake settings, and the one-level achievement. Offline Studio builds store profiles in server memory, so stopping the server ends this test profile. The headless profile spec covers the schema 6 snapshot round-trip and a repaired stale rank.

## Optional native RNG check

This samples only the pure formula. Lune already exercised five million seeded rolls using its integer RNG. The following Studio version exercises Roblox's native `Random`.

```lua
local shared = game:GetService("ReplicatedStorage").Shared
local config = require(shared.Config)
local formulas = require(shared.Formulas)
local rng = Random.new(138922)
local counts = {}
local passes, rawLuck = 1000000, 1e9
for i = 1, passes do
    local id = formulas.rollTitle(rawLuck, rng)
    counts[id] = (counts[id] or 0) + 1
    if i % 50000 == 0 then task.wait() end
end
local remaining = 1
for rank = #config.Titles, 16, -1 do
    local title = config.Titles[rank]
    local trial = formulas.ultraRareTitleLuck(rawLuck) / title.chance
    local mean = passes * remaining * trial
    print(title.id, counts[title.id] or 0, "expected roughly", mean)
    remaining *= 1 - trial
end
```
