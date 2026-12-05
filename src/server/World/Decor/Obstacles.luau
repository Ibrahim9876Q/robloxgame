--!strict

local Bounds = require(script.Parent.Parent.MapBounds)
local MonumentClearance = require(script.Parent.Parent.MonumentClearance)
local Surfaces = require(script.Parent.Parent.Surfaces)
local Placement = require(script.Parent.Placement)

local Obstacles = {}
local V = Vector3.new
local protectedGroups = {
	Boards = true,
	InfoBoards = true,
	Fields = true,
	Gates = true,
	Pads = true,
	RuneAltars = true,
	Lifts = true,
	Trees = true,
	Spawns = true,
}
local ignoredGroups = { Zones = true, Islands = true }
local groundNames = {
	["Island Surface"] = true,
	["Arrival Deck"] = true,
	["Arrival Edge Rim"] = true,
	["Island Arrival Inlay"] = true,
	["Exposed Bedrock"] = true,
	["Lower Stratum"] = true,
}

local function walkwayVolume(part: BasePart): Bounds.Box
	-- Include the player volume above paving as well as the six-stud shoulder.
	local height = 7.5
	local frame = part.CFrame * CFrame.new(0, (part.Size.Y + height) / 2, 0)
	return { frame = frame, size = V(part.Size.X + 12, height, part.Size.Z + 12) }
end

function Obstacles.collect(world: Instance): (Placement.Index, number)
	local index: Placement.Index = {}
	local parts = 0
	local altars = world:FindFirstChild("RuneAltars")
	local function walk(node: Instance, protected: boolean, ignore: boolean)
		local altar = node:GetAttribute("MapAltar")
		local portal = node:GetAttribute("MapFrame")
		local landmark = protected
			or altar ~= nil
			or portal ~= nil
			or node:GetAttribute("MapLift") ~= nil
		local anchor = if altars and typeof(altar) == "string"
			then altars:FindFirstChild(altar)
			else nil
		local landmarkFrame = if typeof(portal) == "CFrame"
			then portal
			elseif anchor and anchor:IsA("BasePart") then anchor.CFrame
			else nil
		if landmarkFrame then
			local bounds = Bounds.group(node, landmarkFrame, function(part)
				return part.Name == "Court Approach Inlay"
			end)
			Placement.insert(index, Placement.volume(bounds, 6, 2.5, 4))
		end
		if node:IsA("BasePart") then
			parts += 1
			local walkway = node:GetAttribute("MapWalkway") == true
				or node.Name == "Paved Way"
				or node.Name == "Road Edge"
			if not ignore and walkway then
				Placement.insert(index, walkwayVolume(node))
			elseif
				not ignore
				and (
					landmark
					or (
						node:GetAttribute("MapGround") ~= true
						and not groundNames[node.Name]
						and (
							node.Transparency < 1
							or node.CanCollide
							or node:GetAttribute("MapProp") == true
						)
					)
				)
			then
				local board = node:GetAttribute("BoardAccent") ~= nil
				local below, above = 0.0, 0.0
				if landmark or board then
					below, above = 2.5, 4
				end
				Placement.insert(
					index,
					Placement.volume(
						if board then Bounds.group(node, node.CFrame) else Bounds.part(node),
						if landmark or board then 6 else 0.52,
						below,
						above
					)
				)
			end
		end
		for _, child in node:GetChildren() do
			walk(child, landmark, ignore)
		end
	end
	for _, group in world:GetChildren() do
		walk(group, protectedGroups[group.Name] == true, ignoredGroups[group.Name] == true)
	end
	for _, part in Surfaces.decorReservations(world) do
		Placement.insert(index, Placement.volume(Bounds.part(part), 6, 0.6, 7.5))
	end
	local monument = MonumentClearance.reservation(world)
	if monument then
		Placement.insert(index, monument)
	end
	return index, parts
end

return Obstacles
