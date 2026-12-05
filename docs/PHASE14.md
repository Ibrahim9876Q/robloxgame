# Phase 14 - owner feedback after the ultra-rare titles (2026-12-04)

Screenshots: `build/refs/phase14/user-01..05-*.webp` - open every one.
The live game now has Phase 13 (commit d83a978). Owner likes the game; these are the next items.

## Owner items

1. **Runes panel and altar boards** (user-01): anything not yet discovered shows `???` everywhere (name,
   boosts, and the altar overhead odds lists, which currently spell out every rune name). For discovered
   runes show progress to the boost cap as `owned / needed-to-max` (e.g. Rune of Dawn `348 / 1000`, then a
   MAX badge). Derive "needed to max" from the cap in `Config/Runes.luau`.
2. **Upgrade boards don't update** (user-02): after buying, the effect text stays at the old value (e.g.
   "x1.18 energy"). Every upgrade card (all boards, all floors, and the menus) must show the CURRENT effect
   and the next level's effect, and refresh immediately on purchase / level change.
3. **Skill tree tabs** (user-03): only show a currency's tab once the player has unlocked or owns that
   currency. Hidden completely otherwise - no "locked" badge.
4. **Skill tree UI**: make it interactive (drag to pan, mouse wheel / pinch to zoom, smooth focus on a
   tapped node), crisper and fuller, same visual language as the rest of the UI.
5. **Directories** (user-04): each floor's directory shows only that floor (no floor tabs).
6. **Bottom menu bar**: keep the design but make the icons and buttons crisp and sharp (no blurry
   icons; consistent stroke, pixel-aligned, scale-safe at phone and desktop sizes).
7. **Ascension progress bar** (top HUD): use a logarithmic scale - progress = log10(current) /
   log10(requirement) (clamped, with a sensible floor for tiny values), so 1T toward 100 octillion shows
   real progress instead of 0.00%. Same treatment for any other "progress to X" bar with huge ranges.
8. **Rebirths** - new prestige layer BETWEEN essence and ascension. A rebirth resets essence and the
   essence upgrades (explicit reset/keep lists in Config, per AGENTS.md) and grants a permanent rebirth
   multiplier. Rebirth requirement grows per rebirth; ascension still resets rebirths. Board + button
   near the essence field, reveal/screen shake, achievements, leaderboard stat. Profile schema bump +
   migration. Balance so the first rebirth comes well before the first ascension.
9. **Spawn sign + global leaderboards** (user-05): the "Essence Incremental" sign becomes a bigger
   floating Blender sign. On top of it and on both sides: three global leaderboards -
   (a) Playtime: Daily (with a reset timer) / Overall toggle;
   (b) Progress: Most Ascensions / Most Rebirths toggle;
   (c) Robux Spent.
   OrderedDataStores with pcall + backoff, refreshed on a sane interval, top 50, player names via
   cached UserService lookups, the viewer's own rank shown. Track daily and total playtime in the profile.
10. **Admin reset**: an owner-only command that works in LIVE servers (allow-list Config.DEV_USER_IDS
    plus a server-side check; never trust the client) that wipes a target player's profile to a fresh
    default (everything 0), including leaderboard entries. Chat command `/resetstats <player|me>` with a
    confirm step. Then the lead will reset the owner's own live progress with it.
11. **Floor 2 redesign**: too many areas at once. Spawn on floor 2 into a BIG spawn plaza that already
    has the floor's main essence field (~25x essence) unlocked, with its upgrades and the floor's rune
    altars around the spawn. From there a gentle spiral MOUNTAIN climb (slope, not stairs) with
    segments/terraces in progression order, each holding the next activity (e.g. Galaxy first, then the
    next, then the next...). Make the intended order obvious by layout (signposts, lit path to the next
    unlocked segment, locked segments dim). Everything Blender-made, same art style.

## Rules
AGENTS.md, docs/phase11/blender-first.md. Server is the only source of truth. DataStore work through
the Data system only. check.ps1 -Fix clean, all Lune specs pass (add specs for new math), no mojibake,
do not commit, never upload, never paid generators. Coordinate in docs/phase14/notes.md (append-only).
If you hit a usage limit you resume in the same thread - continue, do not restart.

## Ownership
| Agent | Items | Files (main) |
|---|---|---|
| 1 | 9, 10 | new `Systems/Leaderboards.luau`, `Systems/AdminService.luau` (or DevChat live-safe split), playtime tracking, Robux-spent tracking hooks, spawn sign builder + leaderboard boards UI |
| 2 | 11 | floor 2 layout/zone files, Layout*, MapMesh floor 2 rebake with agent 5, map specs |
| 3 | 8 | `Systems/Rebirth.luau`, Config/Rebirth, ProfileSchema migration, Formulas, rebirth board/UI hooks with agent 4, specs |
| 4 | 1-7 | client UI: runes panel/altar lists, upgrade cards, skill tree, directories, bottom bar, HUD progress bar; rebirth board/menu UI with agent 3 |
| 5 | art for 9 and 11 | Blender: floating spawn sign + leaderboard frames, floor 2 mountain terrain/segments/props with agent 2 |
