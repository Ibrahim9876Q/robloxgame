--!strict
local Players = game:GetService("Players")
local Types = require(game:GetService("ReplicatedStorage").Shared.Types)
local StateController = require(script.Parent.Parent.Controllers.StateController)
local Gui = require(script.Parent.Components.Gui)
local Tabs = require(script.Parent.Components.Tabs)
local TitlesView = require(script.Parent.TitlesView)
local ClassesView = require(script.Parent.ClassesView)
local Budget = require(script.Parent.WorldGuiBudget)
local Kit = require(script.Parent.Kit)
local MenuView = require(script.Parent.MenuView)

type Tab = "titles" | "classes"
local entries: { Tabs.Entry } = {
	{ id = "titles", name = "Titles", accent = Kit.colors.titles },
	{ id = "classes", name = "Classes", accent = Kit.colors.classes },
}
local available: { [string]: boolean } = { titles = true, classes = true }
local initial: Tab = "titles"

local menu = MenuView.new("Titles & Classes", "titles", Kit.colors.titles, function(parent)
	local tabs = Gui.frame(parent, "AuraTabs", UDim2.fromScale(1, 0.12))
	local body =
		Gui.frame(parent, "AuraContent", UDim2.fromScale(1, 0.86), UDim2.fromScale(0, 0.14))
	local selected = initial
	local function mount(): (Types.ClientState) -> ()
		body:ClearAllChildren()
		local page = Gui.frame(body, selected, UDim2.fromScale(1, 1))
		return if selected == "classes" then ClassesView.new(page) else TitlesView.new(page, false)
	end
	local draw = mount()
	local setTabs: (string, { [string]: boolean }) -> ()
	setTabs = Tabs.new(tabs, entries, function(id)
		local tab = if id == "classes" then "classes" else "titles"
		if tab == selected then
			return
		end
		selected = tab
		draw = mount()
		setTabs(selected, available)
		local state = StateController.get()
		if state then
			draw(state)
		end
		local playerGui = parent:FindFirstAncestorWhichIsA("PlayerGui")
		if playerGui then
			Budget.fit(playerGui, Players.LocalPlayer)
		end
	end)
	setTabs(selected, available)
	return function(state)
		draw(state)
	end
end)

local AurasView = { close = menu.close }

function AurasView.open(parent: Instance, tab: Tab?)
	initial = tab or "titles"
	menu.open(parent)
end

return AurasView
