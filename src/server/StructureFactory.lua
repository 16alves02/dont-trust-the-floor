--!nonstrict
-- Builds the placeable structures from plain Parts. No external assets.

local StructureFactory = {}

local WOOD = Color3.fromRGB(139, 94, 60)
local WOOD_DARK = Color3.fromRGB(105, 70, 44)
local STONE_DARK = Color3.fromRGB(116, 118, 114)
local STONE = Color3.fromRGB(150, 152, 148)
local TEAL = Color3.fromRGB(38, 122, 120)
local CREAM = Color3.fromRGB(244, 231, 199)
local LAMP = Color3.fromRGB(255, 196, 92)

local function part(parent, name, size, cframe, color, material, shape)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	if shape then
		p.Shape = shape
	end
	p.Anchored = true
	p.CanCollide = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local builders = {}

function builders.workbench(model, base)
	local top = part(model, "Top", Vector3.new(6, 0.6, 3.4), base * CFrame.new(0, 2.6, 0), WOOD, Enum.Material.WoodPlanks)
	for _, offset in { Vector3.new(-2.6, 1.3, -1.3), Vector3.new(2.6, 1.3, -1.3), Vector3.new(-2.6, 1.3, 1.3), Vector3.new(2.6, 1.3, 1.3) } do
		part(model, "Leg", Vector3.new(0.5, 2.6, 0.5), base * CFrame.new(offset), WOOD_DARK, Enum.Material.Wood)
	end
	part(model, "ToolBlock", Vector3.new(1.6, 0.8, 1), base * CFrame.new(-1.4, 3.3, 0), TEAL)
	part(model, "PlankStack", Vector3.new(2.2, 0.5, 1.2), base * CFrame.new(1.5, 3.15, 0), CREAM, Enum.Material.WoodPlanks)
	return top
end

function builders.chest(model, base)
	local body = part(model, "Body", Vector3.new(4, 2.2, 2.6), base * CFrame.new(0, 1.1, 0), WOOD, Enum.Material.WoodPlanks)
	part(model, "Lid", Vector3.new(4.3, 0.7, 2.9), base * CFrame.new(0, 2.55, 0), WOOD_DARK, Enum.Material.Wood)
	part(model, "Latch", Vector3.new(0.7, 0.9, 0.2), base * CFrame.new(0, 2, 1.45), TEAL, Enum.Material.Metal)
	return body
end

function builders.lanternPost(model, base)
	local post = part(model, "Post", Vector3.new(0.5, 6.4, 0.5), base * CFrame.new(0, 3.2, 0), WOOD_DARK, Enum.Material.Wood)
	part(model, "Arm", Vector3.new(1.8, 0.4, 0.4), base * CFrame.new(0.7, 6.2, 0), WOOD_DARK, Enum.Material.Wood)
	local lamp = part(model, "Lamp", Vector3.new(1, 1.3, 1), base * CFrame.new(1.4, 5.3, 0), LAMP, Enum.Material.Neon)
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = LAMP
	light.Brightness = 1.2
	light.Range = 18
	light.Parent = lamp
	return post
end

function builders.pathStone(model, base)
	local stone = part(model, "Stone", Vector3.new(3.6, 0.4, 3.6), base * CFrame.new(0, 0.2, 0), STONE, Enum.Material.Slate)
	return stone
end

function builders.fence(model, base)
	local rail = part(model, "Rail", Vector3.new(6, 0.4, 0.3), base * CFrame.new(0, 2.2, 0), WOOD, Enum.Material.WoodPlanks)
	part(model, "RailLow", Vector3.new(6, 0.4, 0.3), base * CFrame.new(0, 1.1, 0), WOOD, Enum.Material.WoodPlanks)
	for _, x in { -2.7, 0, 2.7 } do
		part(model, "Post", Vector3.new(0.5, 3, 0.5), base * CFrame.new(x, 1.5, 0), WOOD_DARK, Enum.Material.Wood)
	end
	return rail
end

function builders.garden(model, base)
	local bed = part(model, "Bed", Vector3.new(6, 1, 4), base * CFrame.new(0, 0.5, 0), WOOD, Enum.Material.WoodPlanks)
	part(model, "Soil", Vector3.new(5.4, 0.5, 3.4), base * CFrame.new(0, 1.1, 0), Color3.fromRGB(92, 66, 48), Enum.Material.Ground)
	for i = 1, 6 do
		local x = -2.2 + (i - 1) % 3 * 2.2
		local z = if i <= 3 then -0.9 else 0.9
		local plant = part(model, "Herb", Vector3.new(1.2, 1.1, 1.2), base * CFrame.new(x, 1.8, z), Color3.fromRGB(84, 170, 96), Enum.Material.Grass, Enum.PartType.Ball)
		plant.CanCollide = false
	end
	return bed
end

function builders.fountain(model, base)
	local basin = part(model, "Basin", Vector3.new(1.6, 6.4, 6.4), base * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.rad(90)), STONE, Enum.Material.Slate, Enum.PartType.Cylinder)
	local water = part(model, "Water", Vector3.new(0.4, 5.6, 5.6), base * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 170, 180), Enum.Material.Glass, Enum.PartType.Cylinder)
	water.Transparency = 0.3
	water.CanCollide = false
	part(model, "Column", Vector3.new(0.9, 3.2, 0.9), base * CFrame.new(0, 2.6, 0), Color3.fromRGB(184, 115, 72), Enum.Material.Metal, Enum.PartType.Cylinder)
	local orb = part(model, "Orb", Vector3.new(1.4, 1.4, 1.4), base * CFrame.new(0, 4.6, 0), Color3.fromRGB(184, 115, 72), Enum.Material.Metal, Enum.PartType.Ball)
	orb.CanCollide = false
	return basin
end

function builders.campfire(model, base)
	local ring = part(model, "StoneRing", Vector3.new(1, 5.6, 5.6), base * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), STONE_DARK, Enum.Material.Rock, Enum.PartType.Cylinder)
	for i = 1, 3 do
		part(model, "Log", Vector3.new(3.4, 0.7, 0.7), base * CFrame.new(0, 1, 0) * CFrame.Angles(0, i * 1.05, 0), WOOD_DARK, Enum.Material.Wood, Enum.PartType.Cylinder)
	end
	local flame = part(model, "Flame", Vector3.new(1.6, 2.4, 1.6), base * CFrame.new(0, 2.2, 0), Color3.fromRGB(255, 150, 70), Enum.Material.Neon, Enum.PartType.Ball)
	flame.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 170, 90)
	light.Brightness = 1.4
	light.Range = 22
	light.Parent = flame
	for _, x in { -4.2, 4.2 } do
		part(model, "SeatLog", Vector3.new(0.9, 4.6, 0.9), base * CFrame.new(x, 0.7, 0) * CFrame.Angles(math.rad(90), 0, 0), WOOD, Enum.Material.Wood, Enum.PartType.Cylinder)
		local seat = Instance.new("Seat")
		seat.Name = "CampfireSeat"
		seat.Size = Vector3.new(2, 0.4, 2)
		seat.CFrame = base * CFrame.new(x, 1.3, 0)
		seat.Transparency = 1
		seat.Anchored = true
		seat.CanCollide = false
		seat.Parent = model
	end
	return ring
end

function builders.shellChime(model, base)
	local post = part(model, "Post", Vector3.new(0.45, 6, 0.45), base * CFrame.new(0, 3, 0), WOOD_DARK, Enum.Material.Wood)
	part(model, "Bar", Vector3.new(3.4, 0.35, 0.35), base * CFrame.new(0, 5.9, 0), WOOD, Enum.Material.Wood)
	for i = 1, 5 do
		local shell = part(model, "Shell", Vector3.new(0.7, 0.9, 0.4), base * CFrame.new(-1.4 + (i - 1) * 0.7, 4.6 - (i % 2) * 0.5, 0),
			Color3.fromRGB(244, 214, 200), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
		shell.CanCollide = false
	end
	return post
end

function builders.sapling(model, base)
	local trunk = part(model, "Trunk", Vector3.new(4.4, 0.8, 0.8), base * CFrame.new(0, 2.2, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD_DARK, Enum.Material.Wood, Enum.PartType.Cylinder)
	for i, offset in { Vector3.new(0, 5.2, 0), Vector3.new(1.2, 4.4, 0.5), Vector3.new(-1.1, 4.6, -0.4) } do
		local leaves = part(model, "Leaves", Vector3.new(3.2, 2.8, 3.2), base * CFrame.new(offset), Color3.fromRGB(84, 170, 96), Enum.Material.Grass, Enum.PartType.Ball)
		leaves.CanCollide = false
	end
	return trunk
end

function StructureFactory.create(structureId, baseCFrame)
	local builder = builders[structureId]
	if not builder then
		return nil
	end
	local model = Instance.new("Model")
	model.Name = structureId
	local primary = builder(model, baseCFrame)
	model.PrimaryPart = primary
	return model
end

return StructureFactory
