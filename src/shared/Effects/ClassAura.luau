--!strict
-- Phase 8 class auras. CONTRACT owned by the lead; BODY owned by agent 5 (VFX).
-- apply(character, classId, getPower): builds the class's aura style on the character.
--   * style comes from the class (Config.Classes[].styleNotes)
--   * colour comes from the player's essence tier (Player attribute "EssenceTier")
--   * size comes from getPower() (0..1+, Player attribute "AuraPower"), mapped to
--     Config.Space.AURA_MIN_SCALE .. AURA_MAX_SCALE; read it every frame/tick so it grows live
-- Returns a cleanup function. Client only (no-op on the server).
local ClassAura = {}

function ClassAura.apply(character: Model, classId: string, getPower: () -> number): () -> ()
	local _ = character
	local _ = classId
	local _ = getPower
	return function() end
end

return ClassAura
