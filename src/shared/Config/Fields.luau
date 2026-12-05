--!strict
local Types = require(script.Parent.Parent.Types)

local list: { Types.FieldDef } = {
	{ id = "pale_field", name = "Pale Field", zone = "pale_hollow", valueMult = 1 },
	{ id = "twilight_field", name = "Twilight Field", zone = "twilight_field", valueMult = 5 },
	{ id = "astral_field", name = "Astral Field", zone = "astral_field", valueMult = 35 },
}

return table.freeze(list)
