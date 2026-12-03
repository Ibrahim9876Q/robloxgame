--!strict
-- Refs 04–11 at 1080p: window ~940×590 px, centered at 50% x and
-- 48% y. ~15 px inset around body content. Kit owns colors and chrome.
local Shared = game:GetService("ReplicatedStorage").Shared
local Types = require(Shared.Types)
local Kit = require(script.Parent.Kit)
local Gui = require(script.Parent.Components.Gui)
local Scope = require(script.Parent.Scope)

local MenuView = {}
type Render = (Types.ClientState) -> ()
type Build = (Frame, () -> ()) -> Render

function MenuView.new(
	title: string,
	icon: string,
	accent: Color3,
	build: Build
): {
	open: (Instance) -> (),
	close: () -> (),
}
	local mounted: Frame? = nil
	local closeMounted: (() -> ())? = nil
	local desktopSize = UDim2.fromScale(0.49, 0.55)

	local function close()
		if closeMounted then
			closeMounted()
		end
	end

	local function open(parent: Instance)
		if mounted then
			mounted:Destroy()
		end
		local window =
			Kit.window(title, { title = title, icon = icon, color = accent, size = desktopSize })
		window.root.Parent = parent
		mounted, closeMounted = window.root, window.close
		local scope = Scope.new(window.root)
		if parent:IsA("GuiObject") then
			local function resize()
				local size = parent.AbsoluteSize
				window.root.Size = if size.X < size.Y
					then UDim2.fromScale(0.91, 0.54)
					elseif size.Y < 600 then UDim2.fromScale(0.72, 0.70)
					else desktopSize
			end
			resize()
			scope.add(parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize))
		end
		scope.onDestroy(function()
			if mounted == window.root then
				mounted, closeMounted = nil, nil
			end
		end)
		scope.add(window.onClosed:Connect(function()
			window.root:Destroy()
		end))
		local inset = Gui.frame(
			window.body,
			"Content",
			UDim2.fromScale(0.967, 0.936),
			UDim2.fromScale(0.0165, 0.032)
		)
		scope.state(build(inset, window.close))
		window.open()
	end

	return { open = open, close = close }
end

return MenuView
