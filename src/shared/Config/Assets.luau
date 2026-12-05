--!strict
export type Layers = { rim: string?, body: string?, core: string?, glow: string? }

return {
	Audio = {
		Ambient = {
			-- Licensed Creator Store tracks from DistroKid.
			Ground = "rbxassetid://98578833790755", -- Ethereal Ambient Pads & Mellow Piano
			Upper = "rbxassetid://120171168442323", -- Ethereal Ambient Arpeggios & Soft Piano
			GroundVolume = 0.12,
			UpperVolume = 0.10,
			UpperFloorHeight = 130, -- In the gap between the ground and upper floors.
			ReducedVolumeScale = 0.5,
			FadeTime = 1.8,
		},
		Shake = {
			-- Spirit Whooshes Low End Airy Growls Fast Bys 7, Pro Sound Effects.
			SoundId = "rbxassetid://9125991236",
			MaxVolume = 0.12,
			Cooldown = 0.8,
		},
	},
	-- Use rbxassetid://<image ID> for each uploaded layer.
	Flipbooks = {
		wisp = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		sparkle = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		spiral = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		orb = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		shockwave = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		crackle = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		rune = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		petal = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		star = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
		smoke = { rim = nil, body = nil, core = nil, glow = nil } :: Layers,
	},
}
