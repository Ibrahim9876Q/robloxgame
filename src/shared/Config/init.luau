--!strict
-- Tunable gameplay values. NOTE: replicated to clients — nothing secret here,
-- and the server never trusts a client-reported value from this file.
-- Balance tables (generators, upgrades, rebirth) go in sibling modules in this folder.

return table.freeze({
	AUTOSAVE_INTERVAL = 60,
})
