--!strict

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Rules = require(ReplicatedStorage.Shared.GlobalLeaderboard)
local UI = script.Parent.Parent.UI
local Board = require(UI.GlobalLeaderboardBoard)
local Budget = require(UI.WorldGuiBudget)
local Scope = require(UI.Scope)
local WorldContext = require(UI.WorldContext)

local GlobalLeaderboardController = {}

function GlobalLeaderboardController.init() end

function GlobalLeaderboardController.start()
	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui") :: PlayerGui
	local folder = ReplicatedStorage:WaitForChild(Rules.FOLDER)
	local sources: { [Rules.Mode]: StringValue } = {}
	for _, id in Rules.modes() do
		local mode: Rules.Mode = id :: Rules.Mode
		local source = folder:WaitForChild(mode)
		if source:IsA("StringValue") then
			sources[mode] = source
		end
	end
	local mounted: { [BasePart]: { surface: SurfaceGui, tick: () -> () } } = {}
	local running = true
	local scope = Scope.new(playerGui)
	local function remove(anchor: Instance)
		if anchor:IsA("BasePart") then
			local record = mounted[anchor]
			if record then
				Budget.detach(record.surface)
			end
		end
	end
	scope.add(CollectionService:GetInstanceRemovedSignal(Rules.TAG):Connect(remove))
	scope.onDestroy(function()
		running = false
		for anchor in mounted do
			remove(anchor)
		end
	end)
	while running do
		local position = WorldContext.position(player)
		if position then
			for _, anchor in CollectionService:GetTagged(Rules.TAG) do
				if not anchor:IsA("BasePart") or not anchor:IsDescendantOf(workspace) then
					continue
				end
				local distance = (position - anchor.Position).Magnitude
				local record = mounted[anchor]
				if record then
					if distance > Budget.DESTROY_RANGE then
						remove(anchor)
					else
						record.tick()
					end
				elseif distance <= Budget.ENABLE_RANGE then
					local category = anchor:GetAttribute("BoardCategory")
					local accent = anchor:GetAttribute("BoardAccent")
					if
						(category == "Playtime" or category == "Progress" or category == "Spending")
						and typeof(accent) == "Color3"
					then
						local surface, tick = Board.build(anchor, category, accent, player, sources)
						mounted[anchor] = { surface = surface, tick = tick }
						surface.Destroying:Once(function()
							mounted[anchor] = nil
						end)
						if not Budget.attach(surface, playerGui, anchor, position) then
							surface:Destroy()
						end
					end
				end
			end
		end
		task.wait(1)
	end
end

return GlobalLeaderboardController
