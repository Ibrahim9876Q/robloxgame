# Phase 13 - ultra-rare titles (owner request, 2026-12-04)

Owner: "screen shake works, also please make more things higher than 1 in 1.5 mil or 1 in 10 mil,
also the game is great."

Today the rarest titles are Celestial Crown (1 in 1.5M) and Primordial Essence (1 in 10M) in
`src/shared/Config/Titles.luau`. Add a new top band of titles rarer than both, Sol's-RNG style, each
with its own Blender-made aura and a bigger reveal than the last.

Proposed band (agents may rename/retune, keep strictly increasing odds and order 16+):
| order | id | name | chance (1 in) |
|---|---|---|---|
| 16 | nebula_sovereign | Nebula Sovereign | 25M |
| 17 | starfall_oracle | Starfall Oracle | 50M |
| 18 | event_horizon | Event Horizon | 100M |
| 19 | quasar_heart | Quasar Heart | 250M |
| 20 | chrono_rift | Chrono Rift | 500M |
| 21 | genesis | Genesis | 1B |
| 22 | the_absolute | The Absolute | 10B |

Rules: AGENTS.md, docs/phase11/blender-first.md (auras are Blender meshes + flipbooks, client
hydration, fallbacks), budgets and Reduced Effects. Server stays the only source of truth for rolls.
Coordinate in docs/phase13/notes.md (append-only). check.ps1 -Fix clean, all Lune specs pass, no
mojibake, do not commit, never upload, never paid generators. If you hit a usage limit you resume in
the same thread - continue, do not restart.

## Ownership
| Agent | Owns |
|---|---|
| 2 | `Config/Titles.luau` (new entries + essenceMult + auraDescription), `Formulas.rollTitle` correctness at tiny probabilities (no float bias; spec that sampling with a seeded Random reaches each band at the right rate, and that luck scaling stays sane), `TitleRanks.luau`, `ProfileSchema` (+ migration only if the stored shape changes), `TitleService` (server-wide announcement event for any roll >= 1 in 1M: player name, title, odds), achievements for first ultra-rare, DevService support for granting the new titles, Lune specs. Check every luck source so 1 in 1B is reachable late game and 1 in 10B stays aspirational; write the expected time-to-roll table in notes.md. |
| 4 | Client: `UI/Theme.luau` colours, `RollSession` reveal - escalating cinematic for >= 1 in 10M (longer build-up, colour flood, slow-mo, rarity banner with odds, strongest screen shake; respect the settings), the server-wide announcement banner/chat line for everyone, `TitlesCollection`/`CollectionIndex`/Rarities board entries (locked silhouettes show odds), `ScreenShake.titleOdds` scaling past 10M. |
| 5 | Blender auras for each new title (escalating spectacle: orbiting planets, event-horizon disc, clock-ring rift, creation burst, etc.), previews in build/screenshots/phase13/blender/agent5/, bake through the existing aura pipeline with fallbacks and Reduced Effects, flipbook sources if needed. Keep particle budgets. |
