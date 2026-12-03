--!strict
local Fx = require(script.Parent.Primitives)
local Textures = require(script.Parent.Textures)

local Sigil = {}

function Sigil.surface(plate: BasePart, face: Enum.NormalId): SurfaceGui
	local surface = Instance.new("SurfaceGui")
	surface.Name = "Projection"
	surface.Face = face
	surface.CanvasSize = Vector2.new(256, 256)
	surface.LightInfluence = 0
	surface.Brightness = 2
	surface.ZOffset = 0.07
	surface.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	surface.Parent = plate
	return surface
end

function Sigil.canvas(pivot: BasePart, diameter: number, offset: CFrame): SurfaceGui
	local plate = Fx.part(
		"SigilPlane",
		Vector3.new(diameter, 0.025, diameter),
		pivot.CFrame * offset,
		Fx.white,
		1
	)
	Fx.weld(plate, pivot)
	plate.Parent = pivot
	return Sigil.surface(plate, Enum.NormalId.Top)
end

function Sigil.image(
	parent: Instance,
	texture: Textures.Key,
	color: Color3,
	scale: number,
	transparency: number,
	z: number
): ImageLabel
	local image = Instance.new("ImageLabel")
	image.Name = texture
	image.BackgroundTransparency = 1
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.Position = UDim2.fromScale(0.5, 0.5)
	image.Size = UDim2.fromScale(scale, scale)
	image.ImageColor3 = color
	image.ImageTransparency = transparency
	image.ScaleType = Enum.ScaleType.Fit
	image.ZIndex = z
	image.Parent = parent
	Textures.bind(image, texture)
	return image
end

function Sigil.spin(image: ImageLabel, seconds: number)
	local direction = math.sign(seconds)
	Fx.tween(
		image,
		TweenInfo.new(math.abs(seconds), Enum.EasingStyle.Linear, Enum.EasingDirection.InOut, -1),
		{
			Rotation = image.Rotation + 360 * direction,
		}
	)
end

return Sigil
