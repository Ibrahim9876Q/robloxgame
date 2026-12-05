# Code map (read this instead of searching; keep it under one page)

Rules: AGENTS.md. Searches skip generated mesh data via `.ignore` - never open files under
`src/shared/Mesh/WorldData`, `src/shared/Mesh/Data`, `src/server/World/MapMesh/Data` (huge one-line blobs).

| Area | Where |
|---|---|
| Balance numbers | `src/shared/Config/*` (Upgrades, Runes, RuneAltars, Titles, Classes, Rebirth, Shop, Zones, Fields, Trees, Currencies, ScreenShake, Assets) |
| Shared types / math | `shared/Types.luau`, `Formulas`, `ProgressionFormulas`, `RuneFormulas`, `Stats`, `TitleRanks`, `FloorAccess`, `Util/BigNum`, `Util/NumberFormat` |
| Save data | `server/Systems/DataService` (DataStore, locks, autosave), `shared/ProfileSchema` (schema + migrations), `server/Systems/StateService` (in-memory state + `mutate`) |
| Economy | `EconomyService` (upgrade buys, ascend), `Rebirth`, `EssenceService` (field drops/pickup), `ProgressService` |
| Runes / titles | `RuneService`, `RuneSampling`, `TitleService`; client `UI/Runes*`, `UI/RollSession`, `UI/TitleReveal`, `UI/Titles*` |
| Floor activities | `EnergyService`, `GalaxyFeeding`, `StarService`, `MoonService` + `shared/LunarMining`, `CometService`, `NebulaService`, `SolarService`, `VoidService`, `ConstellationService`, `TreeService` |
| Shop / money | `ShopService`, `ShopPasses`, `ShopEligibility`, `shared/ReceiptHistory`; client `UI/Shop*` |
| Leaderboards / admin | `Leaderboards`, `shared/GlobalLeaderboard`, `AdminService` (/resetstats); dev-only `DevService`, `DevChat` |
| Travel | `TeleportService`, `FloorLift`; client `UI/TeleportView` |
| World build | `server/Systems/WorldBuilder` -> `server/World/*` (one file per zone: PaleHollow, RuneSanctum, AuraShrine, TwilightField, StormSpire, StarfallIsle, LunarCrater, CometReach, Rift, AstralField, SolarArray, NebulaDrift, VoidSingularity, ConstellationPeak; layout in `Layout*`, `FloorTwoLayout`, `MountainRoutes`; audits `MapAudit`, `Budget`) |
| Blender meshes | bake data in `shared/Mesh/*Data` (ignored); loader `shared/Mesh/BakedMesh`; client hydration `client/Mesh/Hydrator` |
| Effects | `src/shared/Effects/<Name>.luau` (one per effect) |
| Client UI | `client/Controllers/*` (one per feature) + `client/UI/*`; theme `UI/Theme`, kit `UI/Kit`, icons `UI/Icons` |
| Tests | `tests/*.spec.luau` (Lune); `scripts/check.ps1 [-Fix]` = types + selene + stylua |
