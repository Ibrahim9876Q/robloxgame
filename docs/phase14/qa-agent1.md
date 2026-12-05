# Phase 14 Agent 1 QA

Scope: item 9, the spawn sign and global leaderboards, and item 10, the owner reset command.

## Files changed

| Area | Files |
| --- | --- |
| Leaderboard data and rank | `src/shared/GlobalLeaderboard.luau`, `src/server/Persistence/LeaderboardStore.luau`, `src/server/Systems/Leaderboards.luau`, and playtime accrual in `src/server/Systems/StateService.luau` |
| Profile lifecycle and reset | `src/server/Persistence/ProfileStore.luau`, `src/server/Persistence/ProfileReset.luau`, `src/server/Systems/DataService.luau`, and `src/server/Systems/AdminService.luau` |
| Spawn and board UI | `src/server/World/SpawnMonument.luau`, `src/server/Systems/WorldBuilder.luau`, `src/server/World/Lighting.luau`, `src/client/Controllers/GlobalLeaderboardController.luau`, and `src/client/UI/GlobalLeaderboardBoard.luau` |
| Specs and handoff | `tests/GlobalLeaderboard.spec.luau`, `tests/OwnerReset.spec.luau`, `tests/ShopSafety.spec.luau`, `docs/phase14/notes.md`, and this checklist |

## Studio checklist

Use an unpublished or API-disabled Studio session for visual and memory-store QA. Start with two clients, then repeat the board interaction on a phone emulator in portrait and landscape.

- [ ] From Floor 1 arrival, the floating title reads **ESSENCE INCREMENTAL**. Playtime sits on the left, Progress above the sign, and Robux Spent on the right. Check from the arrival circle and from each side as you approach on foot.
- [ ] The sign and all three borders fit their UI faces. Confirm that lettering, crystal trim, and board contents do not overlap or flicker. With EditableMesh disabled, verify the dark title and leaderboard faces still render and the board controls still respond.
- [ ] Click or tap **Daily** and **Overall**, then **Most Ascensions** and **Most Rebirths**. In the two-client session, change modes independently and confirm each viewer sees their own selection and rank.
- [ ] Leave both clients connected long enough for their staggered profile saves and a leaderboard refresh. Confirm Playtime increases and a client's **Your Rank** is visible while viewing a page that omits them. Take one client beyond the spawn area and back to check streaming and UI remounting.
- [ ] Verify page arrows, disabled endpoints, names, and score text on desktop and phone. With more than 50 entries in the isolated QA universe, verify exactly 50 appear across the pages and a player below that cutoff still gets a numeric rank in the footer. Players tied at the same score share the same rank.
- [ ] Verify the Daily board rolls over at 00:00 UTC. Leave one session open through rollover. Its post-midnight seconds should enter the new day, while Overall includes the entire session.
- [ ] Ascend, rebirth, and then pass through the next prestige reset. Check that the global counts follow lifetime Ascensions and Rebirths. The two Progress tabs should show separate ranks.

## Live-only QA in an isolated test experience

Use separate test profiles in a separate test universe. The published experience's OrderedDataStores and the verified creator identity are exercised here. Studio uses memory-only leaderboards and can only reset a memory-backed profile.

- [ ] Join two separate servers. Verify scores from one server appear in the other after publication and refresh. Focus on usernames for players who are no longer connected. Leaderboard writes normally follow the staggered profile save and each board refreshes about every 90 seconds.
- [ ] With a configured QA developer product, verify that an approved transaction adds the receipt's charged amount exactly once, even if the receipt is retried. Confirm free tokens and canceled prompts do not change Robux Spent. This board uses developer-product charges, whose receipts supply the exact amount. Game-pass ownership and pricing are separate. [Roblox MarketplaceService reference](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt)
- [ ] On a disposable profile with progress, issue `/resetstats me` as the allow-listed owner. The private prompt must show the target and a one-time code. Check that an incorrect or expired code leaves the saved profile intact. Request again and enter `/resetstats confirm <code>` within 45 seconds.
- [ ] Confirm the target is disconnected after a successful online reset. On rejoin, inspect the fresh default profile before playing. Currencies, prestige, runes, upgrades, titles, trees, playtime, and recorded spend start fresh. Previously acknowledged receipt IDs are preserved so Roblox redelivery cannot grant them a second time. Platform-owned passes continue to be recognized by Roblox.
- [ ] Reset a disposable account by its exact Roblox username once while it is in the same server and once while it is offline. A target with an active profile in a different server must leave that server before retrying, so the reset never overrides another server's lease.
- [ ] Confirm that the deleted entries vanish from all five ranking modes, then verify the reset survives a rejoin and another autosave. A retry after a temporary OrderedDataStore failure must finish removing the remaining entries before that target can resume gameplay.
- [ ] Check the command from a non-owner account. An allow-listed account belonging to someone other than the verified experience owner must also fail the authorization check. Reusing a consumed confirmation cannot reset anything again.

## Verification and remaining work

- `scripts/check.ps1` passed strict Luau, Selene and StyLua in the shared workspace. All 27 Lune specs passed. The visible primitive audit found zero visible primitives outside the permitted helpers.
- Rojo built `build/Phase14-Agent1.rbxlx` successfully without opening Studio.
- Automated coverage includes UTC day boundaries, rank ties spanning a page boundary, verified owner authorization, confirmation expiry and replay rejection, profile leases, existing receipt handling, and recovery from a partial leaderboard reset.
- The dedicated Studio and isolated live QA cases above remain open. Agent 5 reported a Studio launch crash with exit code `0xC0000005`. The lead owns the actual live reset of the owner's profile.
- The sign and frames use Agent 5's baked Blender meshes. The route for this feature requires no Roblox asset upload.
