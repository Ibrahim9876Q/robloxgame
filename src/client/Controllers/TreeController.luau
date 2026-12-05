--!strict
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Motion = require(Shared.Effects.Motion)
local Types = require(Shared.Types)

local StateController = require(script.Parent.StateController)
local UI = script.Parent.Parent.UI
local Scope = require(UI.Scope)
local SkillTreeView = require(UI.SkillTreeView)
local TreeInput = require(UI.TreeInput)
local WorldContext = require(UI.WorldContext)

local Tree = {}
local zones: { [Types.TreeId]: Types.ZoneId } = {
	galaxy = "starfall_isle",
	lunar = "lunar_crater",
	nebula = "nebula_drift",
	comet = "comet_reach",
	solar = "solar_array",
	void = "void_singularity",
	constellation = "constellation_peak",
}
type Entry = { anchor: BasePart, attachment: Attachment, prompt: ProximityPrompt }

function Tree.init() end

function Tree.start()
	local playerGui = Players.LocalPlayer:WaitForChild("PlayerGui")
	local owner = Instance.new("Folder")
	owner.Name = "AscensionTreeEntries"
	owner.Parent = playerGui
	local scope = Scope.new(owner)
	local entries: { [string]: Entry? } = {}
	scope.onDestroy(function()
		Motion.unwatch(owner)
		for _, entry in entries do
			if entry then
				entry.attachment:Destroy()
			end
		end
	end)

	Motion.watch(owner, 4, function()
		local state = StateController.get()
		local courts = WorldContext.folder("Trees")
		local available = state ~= nil and not SkillTreeView.isOpen()
		for id, zone in zones do
			local anchor = if courts then courts:FindFirstChild(id) else nil
			local entry = entries[id]
			if entry and entry.anchor ~= anchor then
				entry.attachment:Destroy()
				entries[id] = nil
				entry = nil
			end
			if not entry and anchor and anchor:IsA("BasePart") then
				local attachment, prompt = TreeInput.mount(anchor, SkillTreeView.openWorld)
				entry = { anchor = anchor, attachment = attachment, prompt = prompt }
				entries[id] = entry
			end
			if entry then
				entry.prompt.Enabled = available and state ~= nil and state.data.zones[zone] == true
			end
		end
	end)
end

return Tree
