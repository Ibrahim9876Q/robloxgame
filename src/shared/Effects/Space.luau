--!strict
-- Phase 8 space activity visuals. CONTRACT owned by the lead; BODIES owned by agent 5 (VFX).
-- These are deliberately plain placeholders so agent 2 can wire gameplay in parallel; agent 5
-- replaces every body with Sol's-RNG-style effects and keeps the signatures.
-- All functions are client-side visuals: the caller parents/positions what is returned.
local Debris = game:GetService("Debris")

local Types = require(script.Parent.Parent.Types)

local Space = {}

local function ball(name: string, color: Color3, size: number): Model
	local model = Instance.new("Model")
	model.Name = name
	local part = Instance.new("Part")
	part.Name = "Core"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.one * size
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Parent = model
	model.PrimaryPart = part
	return model
end

-- pickups (Starfall stars, Nebula wisps); anchored, no collision/query/touch
function Space.star(): Model
	return ball("Star", Color3.fromRGB(255, 236, 140), 1.2)
end

function Space.nebulaWisp(): Model
	return ball("NebulaWisp", Color3.fromRGB(255, 110, 220), 3)
end

-- flies the pickup to target (or bursts in place), then destroys it
function Space.collect(model: Model, target: BasePart?, kind: Types.ResourceKind)
	local _ = target
	local _ = kind
	model:Destroy()
end

-- Lunar Crater rock; caller pivots it onto the node anchor
function Space.moonNode(): Model
	return ball("MoonNode", Color3.fromRGB(150, 160, 190), 5)
end

function Space.mineHit(node: Model, hpFraction: number)
	local _ = node
	local _ = hpFraction
end

function Space.mineBreak(node: Model)
	local _ = node
end

-- comet streaking from the sky to `target`, arriving at os.clock()-style time `landsAt`
-- (seconds from now = landsAt - workspace:GetServerTimeNow()); destroys itself on arrival
function Space.cometIncoming(target: Vector3, landsAt: number): Model
	local model = ball("CometIncoming", Color3.fromRGB(110, 235, 255), 3)
	model:PivotTo(CFrame.new(target + Vector3.new(0, 200, 0)))
	Debris:AddItem(model, math.max(0.1, landsAt - workspace:GetServerTimeNow()))
	return model
end

-- glowing crash site that stays until the caller destroys it (claimed / faded)
function Space.cometImpact(position: Vector3): Model
	local model = ball("CometImpact", Color3.fromRGB(110, 235, 255), 4)
	model:PivotTo(CFrame.new(position))
	return model
end

function Space.cometClaim(model: Model)
	model:Destroy()
end

-- constellation pad look; pad is the world anchor Part
function Space.constellationPad(pad: BasePart, state: "idle" | "next" | "done")
	pad.Color = if state == "done"
		then Color3.new(1, 1, 1)
		elseif state == "next" then Color3.fromRGB(255, 236, 140)
		else Color3.fromRGB(70, 80, 110)
end

function Space.constellationComplete(center: Vector3, color: Color3)
	local _ = center
	local _ = color
end

export type GalaxyHandle = {
	setState: (stage: number, level: number, progress: number) -> (), -- progress 0..1 to next level
	feed: (from: Vector3, amount: number) -> (), -- stardust streams into the core
	evolve: (stage: number) -> (), -- big cinematic burst
	destroy: () -> (),
}

-- the Galaxy Core centrepiece built on Workspace.World.Galaxy/Core
function Space.galaxy(anchor: BasePart): GalaxyHandle
	local model = ball("GalaxyCore", Color3.fromRGB(255, 236, 140), 8)
	model:PivotTo(anchor.CFrame)
	model.Parent = anchor
	return {
		setState = function(stage: number, level: number, progress: number)
			local _ = stage
			local _ = level
			local _ = progress
		end,
		feed = function(from: Vector3, amount: number)
			local _ = from
			local _ = amount
		end,
		evolve = function(stage: number)
			local _ = stage
		end,
		destroy = function()
			model:Destroy()
		end,
	}
end

-- currency stream pulled into the black hole
function Space.voidFeed(from: Vector3, center: Vector3, color: Color3)
	local _ = from
	local _ = center
	local _ = color
end

-- solar charge glow on the character while standing in the focus
function Space.solarCharge(character: Model, active: boolean)
	local _ = character
	local _ = active
end

return Space
