--!strict
-- Titles collection follows refs 04 and 10: 61 px dark rows and 9 px gaps
-- at 1080p, 1.5 px tinted rims, 3 px corners and ~36 px glossy actions.
-- Slot actions use the same colors and sit beside the collection bonus.
local Players = game:GetService("Players")
local Shared = game:GetService("ReplicatedStorage").Shared
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Types = require(Shared.Types)

local CollectionIndex = require(script.Parent.CollectionIndex)
local Controls = require(script.Parent.Kit.Controls)
local Gui = require(script.Parent.Components.Gui)
local Glyphs = require(script.Parent.Kit.Glyphs)
local Kit = require(script.Parent.Kit)
local Scope = require(script.Parent.Scope)
local Theme = require(script.Parent.Theme)

local rarity = table.clone(Config.Titles)
table.sort(rarity, function(a, b)
	return a.chance > b.chance
end)

local function mount(parent: Frame): (Types.ClientState) -> ()
	local player = Players.LocalPlayer
	local scope = Scope.new(parent)
	local hasSecondSlot = false
	local selectedSlot = 1
	local secondary: string? = nil
	local latest: Types.ClientState? = nil
	local rows: { (Types.ClientState) -> () } = {}
	local function drawRows()
		local state = latest
		if state then
			for _, draw in rows do
				draw(state)
			end
		end
	end
	local indexBonus = Kit.text(parent, "", {
		size = UDim2.fromScale(0.94, 0.06),
		position = UDim2.fromScale(0.032, 0.467),
		colors = { Color3.fromRGB(255, 224, 153), Kit.colors.titles },
		align = Enum.TextXAlignment.Left,
		textSize = 20,
	})
	local slots =
		Gui.frame(parent, "TitleSlots", UDim2.fromScale(0.34, 0.063), UDim2.fromScale(0.625, 0.464))
	slots.Visible = false
	local scroll = Gui.scroll(parent, UDim2.fromScale(1, 0.46), UDim2.fromScale(0, 0.537))
	local function fitSlots()
		local height = parent.AbsoluteSize.Y
		local slotHeight = if hasSecondSlot and height > 0
			then math.clamp(28 / height, 0.063, 0.17)
			else 0.063
		local extra = slotHeight - 0.063
		slots.Size = UDim2.fromScale(0.34, slotHeight)
		indexBonus.Size = UDim2.fromScale(if hasSecondSlot then 0.57 else 0.94, 0.06 + extra)
		scroll.Position = UDim2.fromScale(0, 0.537 + extra)
		scroll.Size = UDim2.fromScale(1, 0.46 - extra)
	end
	local slotButtons: { Controls.Action } = {}
	local function updateSlots()
		local count = player:GetAttribute("TitleSlotCount")
		hasSecondSlot = typeof(count) == "number" and count >= 2
		if not hasSecondSlot then
			selectedSlot = 1
		end
		local equipped = player:GetAttribute("TitleSecondary")
		secondary = if hasSecondSlot and typeof(equipped) == "string" then equipped else nil
		slots.Visible = hasSecondSlot
		fitSlots()
		for slot, button in slotButtons do
			button.setColor(if slot == selectedSlot then Kit.colors.titles else Theme.line)
		end
		drawRows()
	end
	for slot = 1, 2 do
		slotButtons[slot] = Controls.action(
			slots,
			"SLOT " .. slot,
			UDim2.fromScale(0.47, 1),
			UDim2.fromScale((slot - 1) * 0.53, 0),
			Theme.line,
			function()
				if hasSecondSlot and selectedSlot ~= slot then
					selectedSlot = slot
					updateSlots()
				end
			end,
			17
		)
	end
	Kit.divider(parent, { width = UDim.new(0.94, 0), position = UDim2.fromScale(0.5, 0.453) })
	Gui.padding(scroll, 5, 4)
	local layout = Gui.list(scroll, 9)
	local frames: { Frame } = {}
	for index, def in rarity do
		local ultraRare = def.chance >= Theme.titleCinematicOdds
		local labelX = if ultraRare then 0.145 else 0.034
		local row = Kit.panel(scroll, {
			size = UDim2.new(1, 0, 0, 61),
			position = UDim2.fromScale(0, 0),
			border = Theme.line,
		})
		row.Name = def.id
		row.LayoutOrder = index
		table.insert(frames, row)
		local wash = Gui.gradient(row, Theme.raised, Theme.ink, 22)
		row.BackgroundColor3 = Color3.new(1, 1, 1)
		local border = row:FindFirstChildOfClass("UIStroke")
		local name = Kit.text(row, "", {
			size = UDim2.fromScale(0.69 - labelX, 0.44),
			position = UDim2.fromScale(labelX, 0.055),
			align = Enum.TextXAlignment.Left,
			textSize = 20,
		})
		local detail = Kit.text(row, "", {
			size = UDim2.fromScale(0.716 - labelX, 0.36),
			position = UDim2.fromScale(labelX, 0.545),
			align = Enum.TextXAlignment.Left,
			textSize = 15,
			stroke = 1.4,
		})
		detail.FontFace = Kit.font("Bold")
		local equipped = false
		local owned = false
		local equip = Controls.action(
			row,
			"EQUIP",
			UDim2.fromScale(0.235, 0.61),
			UDim2.fromScale(0.735, 0.195),
			def.secondary,
			function()
				if owned then
					Net.event("EquipTitle")
						:FireServer(if equipped then nil else def.id, selectedSlot)
				end
			end,
			17
		)
		equip.setEnabled(false)
		local lastOwned = -1
		local glyph: Frame? = nil
		table.insert(rows, function(state)
			local count = state.data.titles[def.id] or 0
			owned = count > 0
			local activeTitle = if selectedSlot == 2 then secondary else state.data.equippedTitle
			equipped = owned and activeTitle == def.id
			equip.setEnabled(owned)
			equip.label.Text = if equipped then "UNEQUIP" elseif owned then "EQUIP" else "LOCKED"
			if lastOwned ~= count then
				if ultraRare and (not glyph or (lastOwned > 0) ~= owned) then
					if glyph then
						glyph:Destroy()
					end
					local emblem = Glyphs.draw(
						row,
						Theme.titleGlyph(def.id),
						UDim2.fromScale(0.087, 0.76),
						UDim2.fromScale(0.075, 0.5),
						if owned then Theme.readable(def.secondary) else Theme.line
					)
					emblem.AnchorPoint = Vector2.new(0.5, 0.5)
					glyph = emblem
				end
				lastOwned = count
				local tint = if owned
					then def.primary
					elseif ultraRare then def.secondary
					else Theme.line
				name.Text = if owned or def.chance < 1000
					then def.name
					elseif ultraRare then "Undiscovered"
					else "???"
				name.TextColor3 = if owned then Theme.readable(def.primary) else Theme.muted
				if border then
					border.Color = Theme.ink:Lerp(tint, 0.42)
				end
				wash.Color =
					ColorSequence.new(Theme.ink:Lerp(tint, if owned then 0.22 else 0.08), Theme.ink)
				detail.Text = CollectionIndex.titleDetail(def, count)
			end
		end)
	end
	local function resize()
		fitSlots()
		local factor = math.clamp(parent.AbsoluteSize.Y / 450, 0.52, 1.18)
		layout.Padding = UDim.new(0, math.round(9 * factor))
		for _, row in frames do
			row.Size = UDim2.new(1, 0, 0, math.round(61 * factor))
		end
	end
	scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
	scope.add(player:GetAttributeChangedSignal("TitleSlotCount"):Connect(updateSlots))
	scope.add(player:GetAttributeChangedSignal("TitleSecondary"):Connect(updateSlots))
	updateSlots()
	resize()
	return function(state)
		latest = state
		indexBonus.Text = "Title Index: " .. CollectionIndex.detail(state, "titles")
		drawRows()
	end
end

return mount
