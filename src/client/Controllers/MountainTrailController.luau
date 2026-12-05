--!strict

local CollectionService = game:GetService("CollectionService")
local Workspace = game:GetService("Workspace")
local State = require(script.Parent.StateController)

local MountainTrailController = {}
local TAG = "MountainRoute"
local UNLIT = Color3.fromRGB(62, 66, 82)
local UNLIT_TEXT = Color3.fromRGB(169, 169, 188)

function MountainTrailController.start()
	local world = Workspace:FindFirstChild("World")
	if not world then
		return
	end

	local signs: { [BasePart]: boolean } = {}
	local states: { [BasePart]: boolean } = {}
	local function update(part: BasePart)
		local id = part:GetAttribute("MountainDestination")
		local accent = part:GetAttribute("MountainAccent")
		if typeof(id) ~= "string" or typeof(accent) ~= "Color3" then
			return
		end
		local snapshot = State.get()
		local open = snapshot ~= nil and snapshot.data.zones[id] == true
		if states[part] == open then
			return
		end
		states[part] = open

		part.Color = if open then accent else UNLIT
		local visual = part:FindFirstChild("Local Baked Visual")
		if visual and visual:IsA("BasePart") then
			visual.Color = part.Color
		end
		local surface = part:FindFirstChild("Trail Sign")
		local label = surface and surface:FindFirstChild("Destination")
		if label and label:IsA("TextLabel") then
			label.TextColor3 = if open then Color3.new(1, 1, 1):Lerp(accent, 0.33) else UNLIT_TEXT
		end
	end

	local function join(instance: Instance)
		if instance:IsA("BasePart") and instance:IsDescendantOf(world) then
			signs[instance] = true
			update(instance)
		end
	end

	local joined = CollectionService:GetInstanceAddedSignal(TAG):Connect(join)
	local removed = CollectionService:GetInstanceRemovedSignal(TAG):Connect(function(instance)
		if instance:IsA("BasePart") then
			signs[instance], states[instance] = nil, nil
		end
	end)
	for _, instance in CollectionService:GetTagged(TAG) do
		join(instance)
	end
	local changed = State.changed:Connect(function()
		for part in signs do
			update(part)
		end
	end)
	world.Destroying:Once(function()
		joined:Disconnect()
		removed:Disconnect()
		changed:Disconnect()
	end)
end

return MountainTrailController
