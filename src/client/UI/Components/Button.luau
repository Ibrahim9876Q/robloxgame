--!strict
local SoundService = game:GetService("SoundService")
local Theme = require(script.Parent.Parent.Theme)
local Gui = require(script.Parent.Gui)
local Scope = require(script.Parent.Parent.Scope)

local Button = {}
export type Button = {
	root: TextButton,
	face: Frame,
	label: TextLabel,
	setEnabled: (boolean) -> (),
	setAccent: (Color3) -> (),
}

local WHITE = Color3.new(1, 1, 1)
local click: Sound? = nil

local function playClick()
	local sound = click
	if sound then
		SoundService:PlayLocalSound(sound)
		return
	end
	local created = Instance.new("Sound")
	created.Name = "EssenceUiClick"
	created.SoundId = "rbxasset://sounds/volume_slider.ogg"
	created.Volume = 0.24
	created.Parent = SoundService
	click = created
	SoundService:PlayLocalSound(created)
end

script.Destroying:Once(function()
	if click then
		click:Destroy()
	end
end)

function Button.new(
	parent: Instance,
	text: string,
	size: UDim2,
	position: UDim2,
	accent: Color3,
	activate: () -> (),
	maxText: number?
): Button
	local root = Instance.new("TextButton")
	root.Name = "Action"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.Size = size
	root.Position = position
	root.Parent = parent
	local scale = Gui.scale(root)
	local shadow = Gui.frame(root, "Depth", UDim2.fromScale(1, 1), UDim2.fromOffset(0, 4))
	shadow.BackgroundColor3 = Theme.ink
	Gui.corner(shadow, 13)
	local face = Gui.frame(root, "Face", UDim2.fromScale(1, 1))
	face.BackgroundColor3 = WHITE
	Gui.corner(face, 13)
	local gradient = Gui.gradient(face, accent, Theme.surface)
	local stroke = Gui.stroke(face, accent, 2)
	local label = Gui.text(
		face,
		text,
		UDim2.fromScale(0.91, 0.86),
		UDim2.fromScale(0.045, 0.07),
		maxText or 19,
		true
	)
	local scope = Scope.new(root)
	local enabled = true
	local hovered = false
	local pressing = false
	local motion: Tween? = nil
	local currentAccent = accent

	local function paint()
		local tint = if enabled then Theme.vivid(currentAccent) else Theme.line
		gradient.Color = ColorSequence.new(
			tint:Lerp(if enabled then Theme.text else Theme.raised, if enabled then 0.14 else 0.55),
			tint:Lerp(Theme.ink, if enabled then 0.50 else 0.76)
		)
		stroke.Color = tint:Lerp(WHITE, 0.18)
		stroke.Transparency = if enabled then (if hovered then 0.02 else 0.24) else 0.63
		label.TextColor3 = if enabled then Theme.text else Theme.muted
	end

	local function animate(down: boolean)
		if motion then
			motion:Cancel()
		end
		local goal = if not enabled then 1 elseif down then 0.93 elseif hovered then 1.045 else 1
		motion = Theme.tween(scale, if down then Theme.quick else Theme.pop, { Scale = goal })
	end

	local function hover(value: boolean)
		hovered = value
		paint()
		animate(pressing)
	end

	scope.add(root.MouseEnter:Connect(function()
		hover(true)
	end))
	scope.add(root.MouseLeave:Connect(function()
		pressing = false
		hover(false)
	end))
	scope.add(root.SelectionGained:Connect(function()
		hover(true)
	end))
	scope.add(root.SelectionLost:Connect(function()
		hover(false)
	end))
	scope.add(root.MouseButton1Down:Connect(function()
		pressing = true
		animate(true)
	end))
	scope.add(root.MouseButton1Up:Connect(function()
		pressing = false
		animate(false)
	end))
	scope.add(root.Activated:Connect(function()
		if enabled then
			pressing = false
			animate(false)
			playClick()
			activate()
		end
	end))
	scope.onDestroy(function()
		if motion then
			motion:Cancel()
		end
	end)

	local function setEnabled(value: boolean)
		if enabled == value then
			return
		end
		enabled = value
		pressing = false
		root.Interactable = value
		root.Selectable = value
		paint()
		animate(false)
	end

	local function setAccent(value: Color3)
		if currentAccent ~= value then
			currentAccent = value
			paint()
		end
	end

	paint()
	return {
		root = root,
		face = face,
		label = label,
		setEnabled = setEnabled,
		setAccent = setAccent,
	}
end

return Button
