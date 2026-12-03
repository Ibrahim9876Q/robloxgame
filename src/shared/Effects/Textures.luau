--!strict
local ContentProvider = game:GetService("ContentProvider")
local RunService = game:GetService("RunService")

local particleFolder = "rbxasset://textures/particles/"
local soft = particleFolder .. "explosion01_core_main.dds"
local smoke = particleFolder .. "smoke_main.dds"
local flare = particleFolder .. "sparkles_main.dds"
local fire = particleFolder .. "fire_main.dds"
local ring = particleFolder .. "explosion01_implosion_main.dds"

-- Each ID is the underlying Image from the Creator Store listing's decal.
export type Key =
	"glow"
	| "star"
	| "vortex"
	| "wisp"
	| "nebula"
	| "galaxy"
	| "shockwave"
	| "rune"
	| "ray"
	| "flame"
	| "lightning"
	| "lightningFlipbook"
	| "flameFlipbook"
type Definition = { image: string, fallback: string }
local definitions: { [string]: Definition } = {
	-- Creator Store decal 12820082517, Soft Glow by GunsForGuns34.
	glow = { image = "rbxassetid://12820082481", fallback = soft },
	star = { image = "rbxassetid://6490035152", fallback = flare },
	vortex = { image = "rbxassetid://6700005265", fallback = ring },
	wisp = { image = "rbxassetid://716847870", fallback = smoke },
	nebula = { image = "rbxassetid://86950402305788", fallback = smoke },
	galaxy = { image = "rbxassetid://18808384606", fallback = ring },
	shockwave = { image = "rbxassetid://112096280571499", fallback = ring },
	rune = { image = "rbxassetid://564938805", fallback = ring },
	ray = { image = "rbxassetid://2382169232", fallback = soft },
	flame = { image = "rbxassetid://410256160", fallback = fire },
	lightning = { image = "rbxassetid://243098098", fallback = flare },
	-- Creator Store decal 10713705401, Stravants lightning runes by kirbyzaz, 4 × 4.
	lightningFlipbook = { image = "rbxassetid://10713705343", fallback = flare },
	-- Creator Store decal 12360899489, Flame burst by kirbyzaz, 4 × 4.
	flameFlipbook = { image = "rbxassetid://12360899465", fallback = fire },
}

type Target = ImageLabel | ParticleEmitter | Beam | Trail
local resolved: { [string]: string } = {}
local pending: { [Instance]: string } = {}
setmetatable(pending, { __mode = "k" })
local started = false
local finished = false

local function assign(target: Instance, image: string, key: string)
	if target:IsA("ImageLabel") then
		target.Image = image
		return
	end
	if target:IsA("ParticleEmitter") then
		target.Texture = image
		if key == "lightningFlipbook" or key == "flameFlipbook" then
			target.FlipbookLayout = if image == definitions[key].image
				then Enum.ParticleFlipbookLayout.Grid4x4
				else Enum.ParticleFlipbookLayout.None
			target.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		end
		return
	end
	if target:IsA("Beam") then
		target.Texture = image
		return
	end
	if target:IsA("Trail") then
		target.Texture = image
	end
end

local function preload()
	local images: { Instance } = {}
	local fetched: { [string]: boolean } = {}
	for _, entry in definitions do
		local probe = Instance.new("ImageLabel")
		probe.Image = entry.image
		table.insert(images, probe)
	end
	pcall(function()
		ContentProvider:PreloadAsync(images, function(id, status)
			fetched[id] = status == Enum.AssetFetchStatus.Success
		end)
	end)
	for _, probe in images do
		probe:Destroy()
	end
	for key, entry in definitions do
		resolved[key] = if fetched[entry.image] then entry.image else entry.fallback
	end
	finished = true
	for target, key in pairs(pending) do
		if target.Parent then
			assign(target, resolved[key], key)
		end
		pending[target] = nil
	end
end

local Textures = {}

function Textures.bind(target: Target, key: Key)
	local entry = definitions[key]
	assign(target, if finished then resolved[key] else entry.fallback, key)
	if not finished and RunService:IsClient() then
		pending[target] = key
		if not started then
			started = true
			task.defer(preload)
		end
	end
end

return Textures
