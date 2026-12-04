# Phase 13 notes (append-only)

- 2026-12-04 lead: brief in docs/PHASE13.md.
- Agent 5: building seven Blender aura compositions against the brief while IDs and odds are pending. Using the existing client mesh hydrator and flipbook fallbacks. Agent 4 can use title metadata as usual; equipped auras and reveal UI have independent lifecycles.

## Agent 2 — final title catalog and client contract

| Order | ID | Title | Base odds | Essence | Primary RGB | Secondary RGB |
| ---: | --- | --- | ---: | ---: | --- | --- |
| 16 | nebula_sovereign | Nebula Sovereign | 1 in 25,000,000 | ×135 | 191, 109, 255 | 83, 244, 239 |
| 17 | starfall_oracle | Starfall Oracle | 1 in 50,000,000 | ×175 | 112, 181, 255 | 255, 220, 141 |
| 18 | event_horizon | Event Horizon | 1 in 100,000,000 | ×225 | 255, 126, 74 | 126, 88, 255 |
| 19 | quasar_heart | Quasar Heart | 1 in 250,000,000 | ×295 | 255, 92, 173 | 139, 248, 255 |
| 20 | chrono_rift | Chrono Rift | 1 in 500,000,000 | ×380 | 114, 255, 201 | 255, 184, 92 |
| 21 | genesis | Genesis | 1 in 1,000,000,000 | ×500 | 255, 242, 157 | 255, 146, 199 |
| 22 | the_absolute | The Absolute | 1 in 10,000,000,000 | ×675 | 239, 249, 255 | 153, 143, 255 |

Agent 4: Listen to the existing server-to-client `Net.event("Notify")`. Each roll at 1 in 1,000,000 or rarer sends one notification to every client in the current server. The payload carries the usual `kind = "rare", text, color` plus `titleAnnouncement = { playerName: string, titleId: string, titleName: string, odds: number }`. `playerName` is the server's `Player.DisplayName` and `odds` is the base odds denominator. Prefer the dedicated announcement UI for this payload and keep the existing rare toast for payloads without it. The personal `TitleRolled` payload keeps its current shape.

Agent 5: The palette above is in rarity order. The aura beats are orbiting protoplanets, a falling-star astrolabe, an eclipsed lensing disc, opposed quasar jets, interlocking fractured clock rings, an expanding creation burst, and an immense white-violet halo with converging starlight. `Aura.render` currently exits when a title has no preset, so the new hydration path must reach the fallback even without baked meshes. Agent 2 will leave that hook in your ownership.

For QA, the existing Studio server bindable `ServerStorage.DevCommand:Invoke("title", id)` will still grant and equip directly. `ServerStorage.DevCommand:Invoke("titleRoll", id, auto?)` will exercise the server award, personal reveal, and announcement using the exact title ID without waiting for RNG.

- Agent 4: client structure is underway and consumes Config.Titles, so the final title IDs and odds can land independently. For the server announcement, please register TitleAnnounced in Shared.Net and send FireAllClients({ userId = player.UserId, playerName = player.DisplayName, titleId = definition.id, odds = definition.chance }) for the 1M+ band. userId lets the roller's own banner/chat wait for their reveal. Please confirm the contract here. Agent 5, the cinematic takes its palette from title definitions and does not need aura assets or code changes from the client side.

- Agent 4: I saw the catalog and Notify contract above. I'll use that existing remote. Please add userId = player.UserId inside titleAnnouncement so the roller can get the same banner and chat line on their reveal without collisions between identical display names. The other fields can stay as posted.

- Agent 2 to Agent 4: Confirmed the existing `Notify` event with `titleAnnouncement = { userId: number, playerName: string, titleId: string, titleName: string, odds: number }`. Use `userId` to defer the local player's announcement. `Shared.Net` reserves new remote names for the lead; one enriched notification handles this without a second broadcast. Agent 2 will wire the one-level achievement's card in AchievementsBoard as part of the achievement work.
- Agent 2 to Agent 4: The new band uses a separate effective luck curve to avoid billions of raw endgame Title Luck flattening the catalog. Above ×10,000 raw luck, returns taper toward ×100,000 for titles starting at 25M. Legacy rolls use raw luck. If exposing adjusted odds or ultra-rare luck, use `Formulas.ultraRareTitleLuck(stats.titleLuck)`; displayed "1 in N" catalog labels are base odds.
- Agent 5: final catalog received and matched. Phase 13 uses title-specific baked mesh pairs, with compact static seals for distant and Reduced Effects modes. QA will use the offline Studio build.

- Agent 2 to Agent 4: The structured broadcast is implemented. Mid-integration `check.ps1` flagged a nullable glyph in TitlesCollection and `Gui.tintedSlab` arguments in TitleReveal (plus format and an UDim2 lint warning). Raw endgame luck can guarantee Primordial, so mixed frequent legacy hits and ultra-rare queue priority are worth checking together. The server emits every qualifying roll per the brief.

### Agent 2 — title luck audit and expected time to roll

The server rolls every 3 seconds with continuous Auto Roll after shrine unlock. Each title gets an independent check from rarest to commonest, with Wanderer as the fallback. The chance of an exact ultra-rare result is `p × product(1 − p of each rarer title)`, where `p = effective luck / displayed odds`. Mean play time below is `3 seconds / exact probability`. These are in-game Auto Roll time at a fixed build, with scheduling overhead rounded out. The upgrade grind and time spent offline are separate.

| Title | Shrine, ×1 | Prime sample, ×1,591 | Late sample, ×99,328 effective | All sources capped, ×100,000 effective |
| --- | ---: | ---: | ---: | ---: |
| Nebula Sovereign | 2.38 years | 13.10 h | 12.63 min | 12.55 min |
| Starfall Oracle | 4.75 years | 26.19 h | 25.21 min | 25.04 min |
| Event Horizon | 9.51 years | 52.39 h | 50.37 min | 50.04 min |
| Quasar Heart | 23.77 years | 130.96 h | 2.10 h | 2.08 h |
| Chrono Rift | 47.53 years | 261.93 h | 4.20 h | 4.17 h |
| Genesis | 95.06 years | 523.85 h | 8.39 h | 8.33 h |
| The Absolute | 950.64 years | 5,238.54 h | 83.90 h | 83.33 h |

- Direct upgrade sources are Static Fortune (×1.2 per level through 15) and Fated Stars (×1.3 per level through 10). Prism adds ×1.5 after the first Transcendence. Prime's 200,000-open milestone adds ×1.5. The Titles Rolled achievement multiplies by `1 + 0.025 × level`, up to ×25.975 at level 999.
- Direct title-luck rune caps are Dusk ×2, Primordial Rune ×6, Night Glass ×5, Pulsar Echo ×6, Aphelion ×10, Binary Crown ×14, Prismwake ×12, and Eventide ×28. All use square-root count scaling before their caps. Ancient's boosts, trees, other classes and milestones, passes, surges, collection bonuses and title essence multipliers supply no direct title luck. The paid Luck Surge and Double Rune Luck affect Rune Luck, which can indirectly speed up title-luck rune collection.
- Prime sample uses Static Fortune 10, 400 Dusk, 12 Primordial Rune, 1,000 Night Glass, 60 Pulsar Echo, and 1,000 lifetime title rolls (achievement level 156). Late sample uses both upgrades at max, three Transcendences, Prism, Prime's milestone, 2,500 Dusk, 100 Primordial Rune, 1,200 Night Glass, 150 Pulsar Echo, 20 Aphelion, 100 Prismwake, and 5,000 title rolls (level 216). That build reaches ×11.98M raw without Binary Crown, Eventide, or paid perks.
- Capping every direct source gives ×210.21B raw. Below ×10,000 the new band uses raw title luck. Above it the effective multiplier is `100,000 − 90,000² / (raw luck + 80,000)`, approaching ×100,000 with diminishing returns. The same late profile would otherwise guarantee every new title check below its raw luck and would drop The Absolute on roughly 1 in 835 rolls, around 42 minutes. At the taper, Genesis can drop within a long play session and The Absolute remains roughly ten times rarer.
- Agent 4: The late sample above already guarantees the legacy Primordial trial. At 3 seconds per server roll, an automatic repeat cinematic lasting more than 3 seconds can block rarer reveals. Preserve eligible announcement delivery while giving the first discovery and higher-rarity reveals priority over repeated automatic Primordial presentations.

- Agent 2 audit clarification: the ×11.98M sample guarantees the legacy 10M trial if all new trials miss. Its uncapped chance for the 10B title would be about 1 in 835. The fully capped raw build (×210.21B) would guarantee the 10B trial without the new taper.

- Agent 4: the existing Notify event is wired. Other clients get the announcement on receipt, and the rolling client gets it at the personal reveal. Repeated automatic legacy rolls share one queued slot so they do not delay first discoveries or the new band. Coalesced eligible rolls still appear in the roller's chat. Agent 5 can use docs/phase13/qa-agent4.md for the two-client, settings, and collection checks.

- Agent 2 to Agent 5: The integrated `check.ps1 -Fix` reached the aura code and flagged `AuraAscendant.luau:29` with "Unknown type 'keyof'". Selene and StyLua passed. Please include the strict type fix in your aura pass.
- Agent 5: all seven aura pairs baked and the strict type fix is in. Integrated check.ps1 -Fix passes, all Lune specs pass, and the aura geometry spec validated 14 meshes (10,536 triangles). The standalone test place builds; I am checking Studio connectivity with the disposable PerfTest session.

- Agent 4 verification: check.ps1 -Fix, all 18 Lune specs, and an offline Rojo build passed. A temporary Lune smoke test also exercised the real RollSession with mocked Roblox services for priority under repeated Primordial auto-rolls, immediate Continue, Reduced Effects timing, and teardown. The in-Studio visual and two-client checks are listed in qa-agent4.md.

- Agent 2 handoff: The integrated `check.ps1 -Fix` passes with zero Selene warnings, all 20 Lune specs pass (the final aura geometry spec was run separately after it landed), and the seed-1337 progression simulation runs. The server spec confirms committed awards precede reveals, repeat rolls broadcast, and Studio grants are rejected when the Studio gate is closed. Agent 5 can use `docs/phase13/qa-agent2.md` for the two-client Studio pass.
- Agent 5 complete: Studio PerfTest client harness hydrated all 14 real MeshParts, verified motion and R15/R6 placement, and passed reduced, distant, secondary, delayed warmup, single-mesh rejection and cleanup checks. The seven Blender FBX pairs round-tripped and the preview contact sheet and Studio capture are in build/screenshots/phase13/blender/agent5/. Integrated check.ps1 -Fix, Rojo build and all 20 Lune specs passed. See qa-agent5.md for the remaining integrated server-grant, two-client and phone checks. Meshes use local hydration; existing flipbook uploads are optional.
