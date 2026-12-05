--!strict
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local UserInputService = game:GetService("UserInputService")
local Signal = require(Shared.Util.Signal)
local Types = require(Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)

local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)
local Artwork = require(script.Parent.SkillTreeArtwork)
local Overlay = require(script.Parent.SkillTreeOverlay)
local Portals = require(script.Parent.SkillTreePortals)
local Budget = require(script.Parent.WorldGuiBudget)

local SkillTreeView = { onClosed = Signal.new() :: Signal.Signal<> }
type Snapshot = Types.ClientState
type Host = {
	open: (string?, Instance?) -> boolean,
	close: () -> (),
	isOpen: () -> boolean,
}
local host: Host? = nil

local scale = UDim2.fromScale

-- MenuController starts this once so the portal can open the overlay on arrival.
-- The optional callback closes any active dock window before a portal opens it.
function SkillTreeView.start(playerGui: PlayerGui, beforeOpen: (() -> ())?)
	if host then
		return
	end
	local screen = Instance.new("ScreenGui")
	screen.Name = "EssenceSkillTree"
	screen.DisplayOrder = 60
	screen.ResetOnSpawn = false
	screen.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets
	screen.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	screen.Enabled = false
	screen.Parent = playerGui

	local player = Players.LocalPlayer
	local scope = Scope.new(screen)
	local overlay: Frame? = nil
	local backdrop: ScreenGui? = nil
	local marker: Frame? = nil
	local render: ((Snapshot, string?) -> ())? = nil

	local function close()
		local content = overlay
		if content then
			overlay, render = nil, nil
			local old = marker
			marker = nil
			screen.Enabled = false
			content:Destroy()
			if backdrop then
				backdrop:Destroy()
				backdrop = nil
			end
			playerGui:SetAttribute("SkillTreeOpen", false)
			if old then
				old:Destroy()
			end
			Budget.fit(playerGui, player)
			SkillTreeView.onClosed:Fire()
		end
	end

	local function open(treeId: string?, container: Instance?): boolean
		local state = StateController.get()
		if not state or (treeId and not table.find(Overlay.treeIds, treeId)) then
			return false
		end
		if container and (not marker or marker.Parent ~= container) then
			local previous = marker
			local current = Gui.frame(container, "TreeOverlay", scale(0, 0))
			marker = current
			if previous then
				previous:Destroy()
			end
			current.Destroying:Once(function()
				if marker == current then
					marker = nil
					close()
				end
			end)
		end
		if render then
			render(state, treeId)
			return true
		end
		if beforeOpen and not container then
			beforeOpen()
		end
		overlay, render = Overlay.build(screen, state, treeId or "galaxy", close)
		backdrop = Artwork.backdrop(playerGui, screen.DisplayOrder - 1)
		screen.Enabled = true
		playerGui:SetAttribute("SkillTreeOpen", true)
		Budget.fit(playerGui, player)
		return true
	end

	host = {
		open = open,
		close = close,
		isOpen = function()
			return overlay ~= nil
		end,
	}
	scope.onDestroy(function()
		close()
		host = nil
	end)
	scope.state(function(state)
		if render then
			render(state)
		end
	end)
	scope.add(UserInputService.InputBegan:Connect(function(input, processed)
		if
			input.KeyCode == Enum.KeyCode.Escape
			or (not processed and input.KeyCode == Enum.KeyCode.ButtonB)
		then
			close()
		end
	end))
	scope.add(GuiService.MenuOpened:Connect(close))
	Portals.start(screen, Overlay.treeIds, open)
end

function SkillTreeView.open(parent: Instance)
	local playerGui = if parent:IsA("PlayerGui")
		then parent
		else parent:FindFirstAncestorWhichIsA("PlayerGui")
	if playerGui then
		SkillTreeView.start(playerGui)
	end
	local active = host
	if active then
		if active.isOpen() then
			active.close()
		else
			active.open(nil, parent)
		end
	end
end

function SkillTreeView.close()
	local active = host
	if active then
		active.close()
	end
end

function SkillTreeView.isOpen(): boolean
	local active = host
	return active ~= nil and active.isOpen()
end

return SkillTreeView
