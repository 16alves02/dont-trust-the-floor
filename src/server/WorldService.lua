--!nonstrict
-- Procedural Home Island. Everything is built from Parts in code:
-- coast, grass, hill, lighthouse, dock, vegetation, resource nodes and
-- discovery points. One island per player, spaced far apart in one server.

local StructureFactory = require(script.Parent.StructureFactory)

local WorldService = {}

local SAND = Color3.fromRGB(232, 216, 168)
local GRASS = Color3.fromRGB(111, 174, 106)
local GRASS_DARK = Color3.fromRGB(82, 143, 84)
local WOOD = Color3.fromRGB(139, 94, 60)
local WOOD_DARK = Color3.fromRGB(105, 70, 44)
local STONE = Color3.fromRGB(150, 152, 148)
local STONE_DARK = Color3.fromRGB(116, 118, 114)
local WHITE = Color3.fromRGB(246, 243, 234)
local TEAL = Color3.fromRGB(38, 122, 120)
local ROOF = Color3.fromRGB(190, 96, 70)
local LAMP = Color3.fromRGB(255, 196, 92)
local LEAF = Color3.fromRGB(52, 124, 68)
local LEAF_LIGHT = Color3.fromRGB(104, 178, 96)
local CORAL = Color3.fromRGB(232, 122, 90)
local FLOWER_COLORS = {
	Color3.fromRGB(244, 164, 196),
	Color3.fromRGB(255, 214, 120),
	Color3.fromRGB(246, 243, 234),
	Color3.fromRGB(232, 122, 90),
}
local PATH_STONE = Color3.fromRGB(214, 204, 182)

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
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

local function disc(parent, name, radius, height, center, color, material)
	-- Cylinder axis is X; rotate so the flat faces are horizontal.
	return part(
		parent,
		name,
		Vector3.new(height, radius * 2, radius * 2),
		CFrame.new(center) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		material,
		Enum.PartType.Cylinder
	)
end

local function prompt(parent, actionText, objectText, holdDuration)
	local pr = Instance.new("ProximityPrompt")
	pr.ActionText = actionText
	pr.ObjectText = objectText
	pr.HoldDuration = holdDuration or 0.4
	pr.MaxActivationDistance = 12
	pr.RequiresLineOfSight = false
	pr.Parent = parent
	return pr
end

local function tree(parent, position, scale)
	local model = Instance.new("Model")
	model.Name = "Tree"
	model.Parent = parent
	local trunk = part(
		model,
		"Trunk",
		Vector3.new(7 * scale, 1.4 * scale, 1.4 * scale),
		CFrame.new(position + Vector3.new(0, 3.5 * scale, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		WOOD_DARK,
		Enum.Material.Wood,
		Enum.PartType.Cylinder
	)
	trunk.CanCollide = true
	for i, offset in {
		Vector3.new(0, 8.6, 0),
		Vector3.new(2.2, 7.4, 0.8),
		Vector3.new(-2.1, 7.6, -0.6),
		Vector3.new(0.4, 7.2, 2.2),
	} do
		local leaf = part(
			model,
			"Leaves",
			Vector3.new(5.4, 4.6, 5.4) * scale,
			CFrame.new(position + offset * scale),
			if i % 2 == 0 then LEAF_LIGHT else LEAF,
			Enum.Material.Grass,
			Enum.PartType.Ball
		)
		leaf.CanCollide = false
	end
	return model
end

local NODE_LAYOUT = {
	-- resourceId, local position, label
	{ "driftwood", Vector3.new(-38, 0, 44), "Driftwood" },
	{ "driftwood", Vector3.new(30, 0, 52), "Driftwood" },
	{ "driftwood", Vector3.new(-56, 0, 8), "Driftwood" },
	{ "driftwood", Vector3.new(54, 0, -18), "Driftwood" },
	{ "driftwood", Vector3.new(12, 0, 62), "Driftwood" },
	{ "driftwood", Vector3.new(-18, 0, -62), "Driftwood" },
	{ "stone", Vector3.new(-44, 0, -30), "Stone" },
	{ "stone", Vector3.new(42, 0, -38), "Stone" },
	{ "stone", Vector3.new(52, 0, 22), "Stone" },
	{ "stone", Vector3.new(-52, 0, 30), "Stone" },
	{ "stone", Vector3.new(24, 0, -58), "Stone" },
	{ "stone", Vector3.new(-30, 0, -52), "Stone" },
	{ "fiber", Vector3.new(-24, 0, 18), "Fiber plant" },
	{ "fiber", Vector3.new(26, 0, 12), "Fiber plant" },
	{ "fiber", Vector3.new(-36, 0, -12), "Fiber plant" },
	{ "fiber", Vector3.new(38, 0, -6), "Fiber plant" },
	{ "fiber", Vector3.new(-14, 0, -34), "Fiber plant" },
	{ "fiber", Vector3.new(16, 0, -30), "Fiber plant" },
	{ "fiber", Vector3.new(-46, 0, 42), "Fiber plant" },
	{ "fiber", Vector3.new(46, 0, 40), "Fiber plant" },
	{ "shell", Vector3.new(-64, 0, 26), "Shell" },
	{ "shell", Vector3.new(62, 0, 34), "Shell" },
	{ "shell", Vector3.new(-30, 0, 64), "Shell" },
	{ "shell", Vector3.new(40, 0, -56), "Shell" },
}

local TREE_LAYOUT = {
	Vector3.new(-34, 0, -22), Vector3.new(34, 0, -26), Vector3.new(-48, 0, 18),
	Vector3.new(48, 0, 8), Vector3.new(-20, 0, -44), Vector3.new(22, 0, 30),
	Vector3.new(-28, 0, 34), Vector3.new(56, 0, -34), Vector3.new(-58, 0, -28),
	Vector3.new(14, 0, -14), Vector3.new(-12, 0, 8),
}

local DISCOVERIES = {
	{ Vector3.new(-58, 0, 34), "quietCove" },
	{ Vector3.new(44, 0, -50), "oldStones" },
	{ Vector3.new(-8, 0, -64), "northLookout" },
}

-- Deterministic decoration: flowers, grass tufts, shore rocks, foam.
-- Golden-angle scatter keeps it organic without random seeds, and the
-- exclusion keeps spawn, dock path and build centre readable.
local function decorate(model, at, seed)
	for i = 1, 70 do
		local angle = (i + seed) * 2.39996
		local radius = 14 + ((i + seed) * 11) % 50
		local pos = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		if math.abs(pos.X) > 7 or pos.Z < 16 or pos.Z > 50 then
			if i % 3 == 0 then
				local flower = part(model, "Flower", Vector3.new(0.7, 0.7, 0.7),
					CFrame.new(at(pos + Vector3.new(0, 0.55, 0))),
					FLOWER_COLORS[(i % #FLOWER_COLORS) + 1], Enum.Material.SmoothPlastic, Enum.PartType.Ball)
				flower.CanCollide = false
				local stem = part(model, "Stem", Vector3.new(0.16, 0.7, 0.16),
					CFrame.new(at(pos + Vector3.new(0, 0.3, 0))), LEAF, Enum.Material.Grass)
				stem.CanCollide = false
			else
				local tuft = part(model, "GrassTuft", Vector3.new(1.5, 1.1, 1.5),
					CFrame.new(at(pos + Vector3.new(0, 0.45, 0))),
					if i % 2 == 0 then LEAF_LIGHT else GRASS_DARK, Enum.Material.Grass, Enum.PartType.Ball)
				tuft.CanCollide = false
			end
		end
	end
	for i = 1, 14 do
		local angle = i * (math.pi * 2 / 14) + seed
		local pos = Vector3.new(math.cos(angle) * 74, 0, math.sin(angle) * 74)
		local rock = part(model, "ShoreRock", Vector3.new(3.4, 2.2, 3),
			CFrame.new(at(pos + Vector3.new(0, -0.4, 0))) * CFrame.Angles(0, angle, 0),
			STONE_DARK, Enum.Material.Rock, Enum.PartType.Ball)
		rock.CanCollide = false
	end
end

local function pathStones(model, at, fromPos, toPos, count)
	for i = 0, count do
		local t = i / count
		local pos = fromPos:Lerp(toPos, t)
		local offset = Vector3.new(math.sin(i * 1.7) * 1.1, 0, 0)
		local stone = disc(model, "PathStone", 2.1, 0.35, at(pos + offset + Vector3.new(0, 0.18, 0)), PATH_STONE, Enum.Material.Slate)
		stone.CanCollide = false
	end
end

local function lanternPost(model, at, pos)
	part(model, "LanternPost", Vector3.new(0.45, 4.6, 0.45), CFrame.new(at(pos + Vector3.new(0, 2.3, 0))), WOOD_DARK, Enum.Material.Wood)
	local lamp = part(model, "PathLamp", Vector3.new(1.1, 1.3, 1.1), CFrame.new(at(pos + Vector3.new(0, 5, 0))), LAMP, Enum.Material.Glass)
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = LAMP
	light.Brightness = 0.7
	light.Range = 16
	light.Parent = lamp
	part(model, "LanternCap", Vector3.new(1.5, 0.3, 1.5), CFrame.new(at(pos + Vector3.new(0, 5.85, 0))), TEAL, Enum.Material.Metal)
end

function WorldService.buildOcean(parent)
	if parent:FindFirstChild("Ocean") then
		return
	end
	local ocean = part(
		parent,
		"Ocean",
		Vector3.new(8000, 2, 7000), -- covers 8 islands (x 0..3500) and Verdant Reach (z -900)
		CFrame.new(1750, -3.2, -450),
		Color3.fromRGB(46, 140, 150),
		Enum.Material.Glass
	)
	ocean.Transparency = 0.25
	ocean.CanCollide = false
end

-- callbacks: onGather(player, node), onRestore(player), onDock(player), onDiscover(player, title, text)
function WorldService.buildIsland(parent, owner, origin, callbacks)
	local island = {
		owner = owner,
		origin = origin,
		nodes = {},
		placementModels = {},
		discoveryPositions = {},
	}
	local model = Instance.new("Model")
	model.Name = "Island_" .. tostring(owner.UserId)
	model.Parent = parent
	island.model = model

	local function at(localPos)
		return origin + localPos
	end

	-- Terrain
	disc(model, "Sand", 78, 5, at(Vector3.new(0, -2.8, 0)), SAND, Enum.Material.Sand)
	disc(model, "Grass", 66, 5, at(Vector3.new(0, -2.3, 0)), GRASS, Enum.Material.Grass)
	disc(model, "FoamRing", 82, 0.6, at(Vector3.new(0, -2.1, 0)), WHITE, Enum.Material.SmoothPlastic)
	disc(model, "Meadow", 40, 1, at(Vector3.new(-8, -0.1, 6)), GRASS_DARK, Enum.Material.Grass)
	disc(model, "MeadowLight", 26, 0.8, at(Vector3.new(24, -0.05, 18)), LEAF_LIGHT, Enum.Material.Grass)
	-- Microbiomes: rocky north, forest west, sunny clearing east.
	disc(model, "RockyZone", 22, 0.7, at(Vector3.new(30, -0.02, -38)), Color3.fromRGB(168, 166, 156), Enum.Material.Rock)
	disc(model, "ForestFloor", 24, 0.7, at(Vector3.new(-38, -0.02, -16)), Color3.fromRGB(70, 128, 76), Enum.Material.Grass)
	-- Hidden points of interest: message bottle, wreck, odd tree.
	local bottle = part(model, "MessageBottle", Vector3.new(0.8, 1.6, 0.8), CFrame.new(at(Vector3.new(-60, 0.6, 44))) * CFrame.Angles(0, 0, math.rad(70)), Color3.fromRGB(90, 180, 170), Enum.Material.Glass, Enum.PartType.Cylinder)
	bottle.CanCollide = false
	for i = 1, 4 do
		part(model, "WreckPlank", Vector3.new(6, 0.5, 1.6), CFrame.new(at(Vector3.new(58, 0.4, 18 + i * 1.8))) * CFrame.Angles(0, i * 0.4, math.rad(6)), WOOD_DARK, Enum.Material.WoodPlanks)
	end
	tree(model, at(Vector3.new(-52, 0, -44)), 1.9)
	-- Distant horizon silhouettes, revealed as the lighthouse returns.
	island.horizonLights = {}
	for i, offset in { Vector3.new(-420, 0, -520), Vector3.new(380, 0, -620), Vector3.new(-80, 0, -760) } do
		local isle = disc(model, "HorizonIsland", 60 + i * 18, 14, at(offset + Vector3.new(0, -4, 0)), Color3.fromRGB(96, 140, 132), Enum.Material.Grass)
		isle.CanCollide = false
		local beacon = part(model, "HorizonBeacon", Vector3.new(3, 3, 3), CFrame.new(at(offset + Vector3.new(0, 16, 0))), LAMP, Enum.Material.Neon, Enum.PartType.Ball)
		beacon.CanCollide = false
		beacon.Transparency = 1
		table.insert(island.horizonLights, beacon)
	end
	pathStones(model, at, Vector3.new(0, 0, 34), Vector3.new(0, 0, -26), 11)
	pathStones(model, at, Vector3.new(0, 0, 34), Vector3.new(0, 0, 52), 4)
	pathStones(model, at, Vector3.new(0, 0, 30), Vector3.new(-16, 0, 26), 4)
	lanternPost(model, at, Vector3.new(4.5, 0, 22))
	lanternPost(model, at, Vector3.new(-4.5, 0, 2))
	lanternPost(model, at, Vector3.new(4.5, 0, -18))
	decorate(model, at, owner.UserId % 97) -- deterministic per-player seed
	-- Lighthouse hill (top at y = 6) with steps up the south side.
	disc(model, "Hill", 20, 6, at(Vector3.new(0, 3, -48)), GRASS_DARK, Enum.Material.Grass)
	for i = 1, 5 do
		part(
			model,
			"HillStep",
			Vector3.new(8, 1.2, 3.4),
			CFrame.new(at(Vector3.new(0, i * 1.2 - 0.6, -48 + 20 - i * 2.6))),
			STONE,
			Enum.Material.Slate
		)
	end

	-- Spawn clearing + shelter
	-- Plain pad, not a SpawnLocation: neutral spawns could drop a player
	-- on another island. The server teleports each player home instead.
	part(model, "HomeSpawn", Vector3.new(8, 1, 8), CFrame.new(at(Vector3.new(0, 0.6, 34))), TEAL, Enum.Material.SmoothPlastic)
	island.spawnCFrame = CFrame.new(at(Vector3.new(0, 3, 34)), at(Vector3.new(0, 3, -48)))

	local shelter = Instance.new("Model")
	shelter.Name = "Shelter"
	shelter.Parent = model
	for _, offset in { Vector3.new(-5, 3, -4), Vector3.new(5, 3, -4), Vector3.new(-5, 3, 4), Vector3.new(5, 3, 4) } do
		part(shelter, "Post", Vector3.new(0.6, 6, 0.6), CFrame.new(at(Vector3.new(-16, 0, 26) + offset)), WOOD_DARK, Enum.Material.Wood)
	end
	local roof = part(
		shelter,
		"Roof",
		Vector3.new(13, 0.5, 11),
		CFrame.new(at(Vector3.new(-16, 6.6, 26))) * CFrame.Angles(math.rad(8), 0, 0),
		ROOF,
		Enum.Material.SmoothPlastic
	)
	roof.CanCollide = true
	part(shelter, "Bench", Vector3.new(6, 0.5, 2), CFrame.new(at(Vector3.new(-16, 1.6, 28))), WOOD, Enum.Material.WoodPlanks)
	part(shelter, "Crate", Vector3.new(2.4, 2.4, 2.4), CFrame.new(at(Vector3.new(-12, 1.2, 23))), WOOD, Enum.Material.WoodPlanks)

	-- Build zone markers
	for _, corner in { Vector3.new(-44, 0, -44), Vector3.new(44, 0, -44), Vector3.new(-44, 0, 44), Vector3.new(44, 0, 44) } do
		local marker = part(model, "BuildMarker", Vector3.new(1, 2.4, 1), CFrame.new(at(corner + Vector3.new(0, 1.2, 0))), TEAL)
		marker.CanCollide = false
	end

	-- Vegetation
	for i, pos in TREE_LAYOUT do
		tree(model, at(pos), 0.9 + (i % 3) * 0.18)
	end
	for i = 1, 26 do
		local angle = i * 2.39996 -- golden angle scatter
		local radius = 18 + (i * 7) % 44
		local pos = Vector3.new(math.cos(angle) * radius, 0, math.sin(angle) * radius)
		if math.abs(pos.X) > 6 or pos.Z < 20 or pos.Z > 48 then
			local bush = part(
				model,
				"Bush",
				Vector3.new(2.6, 1.8, 2.6),
				CFrame.new(at(pos + Vector3.new(0, 0.8, 0))),
				if i % 2 == 0 then LEAF else LEAF_LIGHT,
				Enum.Material.Grass,
				Enum.PartType.Ball
			)
			bush.CanCollide = false
		end
	end

	-- Resource nodes
	for index, entry in NODE_LAYOUT do
		local resourceId, localPos, label = entry[1], entry[2], entry[3]
		local nodeModel = Instance.new("Model")
		nodeModel.Name = "Node_" .. resourceId .. "_" .. index
		nodeModel.Parent = model
		local primary
		if resourceId == "driftwood" then
			primary = part(
				nodeModel,
				"Log",
				Vector3.new(7, 1.6, 1.6),
				CFrame.new(at(localPos + Vector3.new(0, 0.8, 0))) * CFrame.Angles(0, index * 0.7, 0),
				Color3.fromRGB(196, 170, 132),
				Enum.Material.Wood,
				Enum.PartType.Cylinder
			)
		elseif resourceId == "stone" then
			primary = part(
				nodeModel,
				"Rock",
				Vector3.new(4.4, 3.4, 4),
				CFrame.new(at(localPos + Vector3.new(0, 1.4, 0))) * CFrame.Angles(0, index * 0.9, 0),
				STONE_DARK,
				Enum.Material.Rock,
				Enum.PartType.Ball
			)
			part(nodeModel, "RockSmall", Vector3.new(2.4, 1.8, 2.2), CFrame.new(at(localPos + Vector3.new(2.4, 0.8, 1))), STONE, Enum.Material.Rock, Enum.PartType.Ball)
		elseif resourceId == "shell" then
			primary = part(
				nodeModel,
				"Shell",
				Vector3.new(1.8, 1.2, 1.8),
				CFrame.new(at(localPos + Vector3.new(0, 0.5, 0))),
				Color3.fromRGB(244, 214, 200),
				Enum.Material.SmoothPlastic,
				Enum.PartType.Ball
			)
			primary.CanCollide = false
		elseif resourceId == "copper" then
			primary = part(
				nodeModel,
				"CopperRock",
				Vector3.new(4.2, 3.2, 3.8),
				CFrame.new(at(localPos + Vector3.new(0, 1.3, 0))) * CFrame.Angles(0, index * 0.8, 0),
				Color3.fromRGB(150, 104, 78),
				Enum.Material.Rock,
				Enum.PartType.Ball
			)
			part(nodeModel, "CopperVein", Vector3.new(1.6, 1, 0.6), CFrame.new(at(localPos + Vector3.new(1.2, 2, 1.4))), Color3.fromRGB(214, 130, 80), Enum.Material.Metal)
		else
			primary = part(
				nodeModel,
				"Plant",
				Vector3.new(2.6, 3, 2.6),
				CFrame.new(at(localPos + Vector3.new(0, 1.4, 0))),
				Color3.fromRGB(84, 160, 96),
				Enum.Material.Grass,
				Enum.PartType.Ball
			)
			primary.CanCollide = false
			for j = 1, 3 do
				local stalk = part(
					nodeModel,
					"Stalk",
					Vector3.new(0.3, 3.6, 0.3),
					CFrame.new(at(localPos + Vector3.new((j - 2) * 0.9, 1.8, (j % 2) * 0.8 - 0.4)))
						* CFrame.Angles(math.rad((j - 2) * 10), 0, math.rad((j - 2) * 12)),
					Color3.fromRGB(64, 138, 78),
					Enum.Material.Grass
				)
				stalk.CanCollide = false
			end
		end
		nodeModel.PrimaryPart = primary
		local node = {
			id = index,
			resourceId = resourceId,
			model = nodeModel,
			primary = primary,
			position = at(localPos),
			available = true,
		}
		node.prompt = prompt(primary, "Gather", label, 0.5)
		node.prompt.Triggered:Connect(function(player)
			callbacks.onGather(player, island, node)
		end)
		island.nodes[index] = node
	end

	-- Lighthouse
	local lighthouse = Instance.new("Model")
	lighthouse.Name = "Lighthouse"
	lighthouse.Parent = model
	local basePos = at(Vector3.new(0, 6, -48))
	disc(lighthouse, "Base", 7, 3, basePos + Vector3.new(0, 1.5, 0), STONE_DARK, Enum.Material.Rock)
	local towerColors = { WHITE, TEAL, WHITE, TEAL, WHITE }
	for i = 1, 5 do
		disc(lighthouse, "Tower" .. i, 5.4 - i * 0.35, 5, basePos + Vector3.new(0, 3 + i * 5 - 2.5, 0), towerColors[i])
	end
	disc(lighthouse, "Gallery", 5.2, 1, basePos + Vector3.new(0, 28.5, 0), STONE_DARK, Enum.Material.Metal)
	local lampRoom = part(
		lighthouse,
		"LampRoom",
		Vector3.new(5, 5, 5),
		CFrame.new(basePos + Vector3.new(0, 31.5, 0)),
		Color3.fromRGB(90, 100, 104),
		Enum.Material.Glass
	)
	lampRoom.Transparency = 0.35
	local lamp = part(lighthouse, "Lamp", Vector3.new(2.6, 2.6, 2.6), CFrame.new(basePos + Vector3.new(0, 31.5, 0)), Color3.fromRGB(120, 120, 116), Enum.Material.SmoothPlastic, Enum.PartType.Ball)
	lamp.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = LAMP
	light.Brightness = 0
	light.Range = 90
	light.Parent = lamp
	part(lighthouse, "Roof", Vector3.new(7, 3.4, 7), CFrame.new(basePos + Vector3.new(0, 35.6, 0)) * CFrame.Angles(0, math.rad(45), 0), ROOF)
	for i = 1, 3 do
		local window = part(lighthouse, "Window", Vector3.new(1.4, 2, 0.3),
			CFrame.new(basePos + Vector3.new(0, 6 + i * 6, 4.6 - i * 0.35)), LAMP, Enum.Material.Glass)
		window.CanCollide = false
	end
	for i = 1, 10 do
		local angle = i * (math.pi * 2 / 10)
		part(lighthouse, "Railing", Vector3.new(0.22, 1.6, 0.22),
			CFrame.new(basePos + Vector3.new(math.cos(angle) * 4.8, 29.8, math.sin(angle) * 4.8)),
			STONE_DARK, Enum.Material.Metal)
	end
	local door = part(lighthouse, "Door", Vector3.new(3, 5.4, 0.4), CFrame.new(basePos + Vector3.new(0, 2.7, 5.2)), WOOD_DARK, Enum.Material.Wood)
	part(lighthouse, "DoorArch", Vector3.new(4.2, 0.7, 0.6), CFrame.new(basePos + Vector3.new(0, 5.7, 5.2)), CORAL, Enum.Material.SmoothPlastic)
	island.lamp = lamp
	island.lampLight = light
	island.lighthousePosition = basePos
	local restorePrompt = prompt(door, "Restore", "Lighthouse", 0.6)
	restorePrompt.Triggered:Connect(function(player)
		callbacks.onRestore(player, island)
	end)
	island.restorePrompt = restorePrompt
	-- Scaffold while broken, removed as restoration progresses.
	local scaffold = Instance.new("Model")
	scaffold.Name = "Scaffold"
	scaffold.Parent = lighthouse
	for _, x in { -6.5, 6.5 } do
		part(scaffold, "ScaffoldPost", Vector3.new(0.6, 22, 0.6), CFrame.new(basePos + Vector3.new(x, 11, 4)), WOOD, Enum.Material.Wood)
	end
	for i = 1, 3 do
		part(scaffold, "ScaffoldPlank", Vector3.new(14, 0.5, 2.4), CFrame.new(basePos + Vector3.new(0, i * 7, 4)), WOOD, Enum.Material.WoodPlanks)
	end
	island.scaffold = scaffold

	-- Dock and boat
	local dock = Instance.new("Model")
	dock.Name = "Dock"
	dock.Parent = model
	for i = 0, 6 do
		part(dock, "Plank", Vector3.new(7, 0.5, 3), CFrame.new(at(Vector3.new(0, 0.8, 52 + i * 3))), WOOD, Enum.Material.WoodPlanks)
	end
	for _, x in { -3.2, 3.2 } do
		for i = 0, 3 do
			part(dock, "Piling", Vector3.new(0.7, 4.4, 0.7), CFrame.new(at(Vector3.new(x, -0.8, 52 + i * 6))), WOOD_DARK, Enum.Material.Wood)
		end
	end
	local boat = Instance.new("Model")
	boat.Name = "Boat"
	boat.Parent = dock
	part(boat, "Hull", Vector3.new(4.6, 1.8, 9), CFrame.new(at(Vector3.new(7, -0.6, 64))), TEAL, Enum.Material.WoodPlanks)
	part(boat, "Mast", Vector3.new(0.4, 9, 0.4), CFrame.new(at(Vector3.new(7, 4, 64))), WOOD_DARK, Enum.Material.Wood)
	local sail = part(boat, "Sail", Vector3.new(0.2, 6, 4.6), CFrame.new(at(Vector3.new(7, 4.6, 66))), WHITE)
	sail.CanCollide = false
	island.sail = sail
	part(boat, "HullStripe", Vector3.new(4.8, 0.5, 9.2), CFrame.new(at(Vector3.new(7, 0.1, 64))), CORAL, Enum.Material.WoodPlanks)
	local flag = part(boat, "Flag", Vector3.new(0.15, 1.1, 2), CFrame.new(at(Vector3.new(7, 8.8, 65))), CORAL)
	flag.CanCollide = false
	for i, x in { -3.4, 3.4 } do
		part(dock, "FlagPost", Vector3.new(0.35, 6, 0.35), CFrame.new(at(Vector3.new(x, 3.6, 53))), WOOD_DARK, Enum.Material.Wood)
		local banner = part(dock, "Banner", Vector3.new(0.15, 1.4, 2.4), CFrame.new(at(Vector3.new(x, 6, 54.4))), if i == 1 then TEAL else CORAL)
		banner.CanCollide = false
	end
	local dockPost = part(dock, "DockPost", Vector3.new(0.7, 4.6, 0.7), CFrame.new(at(Vector3.new(-3, 2.4, 54))), WOOD_DARK, Enum.Material.Wood)
	local dockPrompt = prompt(dockPost, "Sail", "Visit other wayfarers", 0.3)
	dockPrompt.Triggered:Connect(function(player)
		callbacks.onDock(player, island)
	end)
	local guestbook = part(dock, "Guestbook", Vector3.new(2.4, 3, 0.4), CFrame.new(at(Vector3.new(-3, 2.2, 50))), WOOD, Enum.Material.WoodPlanks)
	local guestPrompt = prompt(guestbook, "Sign guestbook", "Leave a kind word", 0.3)
	guestPrompt.Triggered:Connect(function(player)
		callbacks.onGuestbook(player, island)
	end)
	local fishPost = part(dock, "FishingPost", Vector3.new(0.7, 4.6, 0.7), CFrame.new(at(Vector3.new(3, 2.4, 68))), WOOD_DARK, Enum.Material.Wood)
	local fishPrompt = prompt(fishPost, "Fish", "Golden-hour fishing", 0.4)
	fishPrompt.Triggered:Connect(function(player)
		callbacks.onFish(player, island)
	end)
	island.dockCFrame = CFrame.new(at(Vector3.new(0, 3, 56)), at(Vector3.new(0, 3, 34)))
	island.dockPosition = at(Vector3.new(0, 2, 54))

	-- Discovery points
	for _, entry in DISCOVERIES do
		local pos, discoveryId = entry[1], entry[2]
		local stone = part(model, "DiscoveryStone", Vector3.new(2, 3.4, 1), CFrame.new(at(pos + Vector3.new(0, 1.7, 0))), STONE, Enum.Material.Slate)
		local rune = part(model, "DiscoveryRune", Vector3.new(0.9, 0.9, 0.2), CFrame.new(at(pos + Vector3.new(0, 2.2, 0.6))), LAMP, Enum.Material.Neon, Enum.PartType.Ball)
		rune.CanCollide = false
		island.discoveryPositions[discoveryId] = at(pos)
		local pr = prompt(stone, "Look closer", "Discovery", 0.3)
		pr.Triggered:Connect(function(player)
			callbacks.onDiscover(player, island, discoveryId)
		end)
	end

	-- Placements folder
	local placements = Instance.new("Folder")
	placements.Name = "Placements"
	placements.Parent = model
	island.placementsFolder = placements

	return island
end

-- Shared expedition region: Verdant Reach. One island for the whole
-- server, cooperative gathering, no building, no ownership.
function WorldService.buildExpedition(parent, origin, callbacks)
	local island = { owner = nil, origin = origin, nodes = {}, placementModels = {}, discoveryPositions = {}, isExpedition = true }
	local model = Instance.new("Model")
	model.Name = "VerdantReach"
	model.Parent = parent
	island.model = model
	local function at(localPos)
		return origin + localPos
	end
	disc(model, "Sand", 84, 5, at(Vector3.new(0, -2.8, 0)), SAND, Enum.Material.Sand)
	disc(model, "Grass", 72, 5, at(Vector3.new(0, -2.3, 0)), Color3.fromRGB(74, 150, 88), Enum.Material.Grass)
	disc(model, "FoamRing", 88, 0.6, at(Vector3.new(0, -2.1, 0)), WHITE, Enum.Material.SmoothPlastic)
	disc(model, "CanopyHill", 30, 8, at(Vector3.new(-18, 2, -30)), GRASS_DARK, Enum.Material.Grass)
	disc(model, "MossPatch", 24, 0.8, at(Vector3.new(26, -0.05, 16)), LEAF_LIGHT, Enum.Material.Grass)
	pathStones(model, at, Vector3.new(0, 0, 58), Vector3.new(18, 0, -26), 12)
	lanternPost(model, at, Vector3.new(5, 0, 40))
	lanternPost(model, at, Vector3.new(12, 0, -8))
	decorate(model, at, 17)
	-- Ruins: doorway and broken columns
	local ruins = Instance.new("Model")
	ruins.Name = "Ruins"
	ruins.Parent = model
	for _, offset in { Vector3.new(-4, 5, 0), Vector3.new(4, 5, 0) } do
		part(ruins, "DoorPost", Vector3.new(2, 10, 2), CFrame.new(at(Vector3.new(18, 0, -34) + offset)), STONE, Enum.Material.Slate)
	end
	part(ruins, "Lintel", Vector3.new(12, 2, 2.4), CFrame.new(at(Vector3.new(18, 10.6, -34))), STONE_DARK, Enum.Material.Slate)
	for i = 1, 6 do
		local vine = part(ruins, "Vine", Vector3.new(1.6, 2.4, 1.6),
			CFrame.new(at(Vector3.new(12 + i * 2, 9.4 - (i % 3), -33))), LEAF, Enum.Material.Grass, Enum.PartType.Ball)
		vine.CanCollide = false
	end
	for i, offset in { Vector3.new(-14, 0, -18), Vector3.new(34, 0, -14), Vector3.new(6, 0, -52), Vector3.new(-38, 0, 6) } do
		local height = 4 + i * 1.6
		part(ruins, "Column", Vector3.new(height, 2.2, 2.2), CFrame.new(at(offset + Vector3.new(0, height / 2, 0))) * CFrame.Angles(0, 0, math.rad(90)), STONE, Enum.Material.Slate, Enum.PartType.Cylinder)
	end
	for i, pos in TREE_LAYOUT do
		tree(model, at(pos * 1.15), 1.15 + (i % 3) * 0.22)
	end
	tree(model, at(Vector3.new(-18, 6, -30)), 1.7)
	-- Dock
	for i = 0, 6 do
		part(model, "DockPlank", Vector3.new(7, 0.5, 3), CFrame.new(at(Vector3.new(0, 0.8, 58 + i * 3))), WOOD, Enum.Material.WoodPlanks)
	end
	local dockPost = part(model, "DockPost", Vector3.new(0.7, 4.6, 0.7), CFrame.new(at(Vector3.new(-3, 2.4, 60))), WOOD_DARK, Enum.Material.Wood)
	local returnPrompt = prompt(dockPost, "Sail home", "Verdant Reach dock", 0.3)
	returnPrompt.Triggered:Connect(function(player)
		callbacks.onExpeditionReturn(player)
	end)
	island.dockCFrame = CFrame.new(at(Vector3.new(0, 3, 62)), at(Vector3.new(0, 3, 0)))
	island.dockPosition = at(Vector3.new(0, 2, 60))
	-- Nodes
	local layout = {
		{ "copper", Vector3.new(-30, 0, -44), "Copper vein" },
		{ "copper", Vector3.new(40, 0, -28), "Copper vein" },
		{ "copper", Vector3.new(24, 0, 18), "Copper vein" },
		{ "copper", Vector3.new(-48, 0, -8), "Copper vein" },
		{ "herb", Vector3.new(-12, 0, 22), "Verdant herb" },
		{ "herb", Vector3.new(30, 0, 34), "Verdant herb" },
		{ "herb", Vector3.new(-40, 0, 30), "Verdant herb" },
		{ "herb", Vector3.new(48, 0, 6), "Verdant herb" },
		{ "herb", Vector3.new(2, 0, -18), "Verdant herb" },
		{ "driftwood", Vector3.new(-52, 0, 40), "Driftwood" },
		{ "stone", Vector3.new(52, 0, -40), "Stone" },
		{ "fiber", Vector3.new(-24, 0, -6), "Fiber plant" },
	}
	for index, entry in layout do
		local resourceId, localPos, label = entry[1], entry[2], entry[3]
		local nodeModel = Instance.new("Model")
		nodeModel.Name = "ExpeditionNode_" .. resourceId .. "_" .. index
		nodeModel.Parent = model
		local primary
		if resourceId == "copper" or resourceId == "stone" then
			primary = part(nodeModel, "Rock", Vector3.new(4.4, 3.4, 4), CFrame.new(at(localPos + Vector3.new(0, 1.4, 0))), if resourceId == "copper" then Color3.fromRGB(150, 104, 78) else STONE_DARK, Enum.Material.Rock, Enum.PartType.Ball)
			if resourceId == "copper" then
				part(nodeModel, "Vein", Vector3.new(1.8, 1, 0.6), CFrame.new(at(localPos + Vector3.new(1.4, 2.1, 1.5))), Color3.fromRGB(214, 130, 80), Enum.Material.Metal)
			end
		elseif resourceId == "driftwood" then
			primary = part(nodeModel, "Log", Vector3.new(7, 1.6, 1.6), CFrame.new(at(localPos + Vector3.new(0, 0.8, 0))) * CFrame.Angles(0, index, 0), Color3.fromRGB(196, 170, 132), Enum.Material.Wood, Enum.PartType.Cylinder)
		else
			primary = part(nodeModel, "Plant", Vector3.new(2.8, 3.2, 2.8), CFrame.new(at(localPos + Vector3.new(0, 1.5, 0))), if resourceId == "herb" then Color3.fromRGB(70, 190, 110) else Color3.fromRGB(84, 160, 96), Enum.Material.Grass, Enum.PartType.Ball)
			primary.CanCollide = false
		end
		nodeModel.PrimaryPart = primary
		local node = { id = 1000 + index, resourceId = resourceId, model = nodeModel, primary = primary, position = at(localPos), available = true }
		node.prompt = prompt(primary, "Gather", label, 0.5)
		node.prompt.Triggered:Connect(function(player)
			callbacks.onGather(player, island, node)
		end)
		island.nodes[index] = node
	end
	-- Discoveries
	for _, entry in {
		{ Vector3.new(18, 0, -30), "verdantRuins" },
		{ Vector3.new(-30, 0, -40), "copperVein" },
		{ Vector3.new(-18, 6, -24), "keeperCache" },
	} do
		local pos, discoveryId = entry[1], entry[2]
		local stone = part(model, "DiscoveryStone", Vector3.new(2, 3.4, 1), CFrame.new(at(pos + Vector3.new(0, 1.7, 0))), STONE, Enum.Material.Slate)
		island.discoveryPositions[discoveryId] = at(pos)
		local pr = prompt(stone, "Look closer", "Discovery", 0.3)
		pr.Triggered:Connect(function(player)
			callbacks.onDiscover(player, island, discoveryId)
		end)
	end
	return island
end

function WorldService.setNodeAvailable(node, available)
	node.available = available
	for _, descendant in node.model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = if available then 0 else 1
			descendant.CanCollide = available and descendant.Name ~= "Plant" and descendant.Name ~= "Stalk"
		elseif descendant:IsA("ProximityPrompt") then
			descendant.Enabled = available
		end
	end
end

function WorldService.applyLighthouseStage(island, stage)
	if island.horizonLights then
		for i, beacon in island.horizonLights do
			beacon.Transparency = if stage >= i then 0 else 1
		end
	end
	if stage >= 3 then
		island.lamp.Color = LAMP
		island.lamp.Material = Enum.Material.Neon
		island.lampLight.Brightness = 2.4
		island.restorePrompt.Enabled = false
		if island.scaffold then
			island.scaffold.Parent = nil
		end
	else
		island.lamp.Color = Color3.fromRGB(120, 120, 116)
		if island.scaffold then
			island.scaffold.Parent = if stage < 2 then island.model else nil
		end
		island.lamp.Material = Enum.Material.SmoothPlastic
		island.lampLight.Brightness = if stage >= 1 then 0.35 else 0
		island.restorePrompt.Enabled = true
	end
end

function WorldService.addPlacement(island, placement)
	local worldPos = island.origin + Vector3.new(placement.x, 0.3, placement.z)
	local cframe = CFrame.new(worldPos) * CFrame.Angles(0, math.rad(placement.rotation), 0)
	local model = StructureFactory.create(placement.structureId, cframe)
	if not model then
		return nil
	end
	model:SetAttribute("PlacementId", placement.id)
	model:SetAttribute("OwnerUserId", island.owner.UserId)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant:SetAttribute("PlacementId", placement.id)
		end
	end
	model.Parent = island.placementsFolder
	island.placementModels[placement.id] = model
	return model
end

function WorldService.removePlacement(island, placementId)
	local model = island.placementModels[placementId]
	if model then
		model:Destroy()
		island.placementModels[placementId] = nil
	end
end

local SAIL_COLORS = {
	driftwoodSail = Color3.fromRGB(196, 170, 132),
	starChartSail = Color3.fromRGB(38, 52, 96),
	verdantCloak = Color3.fromRGB(96, 168, 92),
	keeperLantern = Color3.fromRGB(255, 196, 92),
}

function WorldService.applyCosmetic(island, cosmeticId)
	if island.sail then
		island.sail.Color = SAIL_COLORS[cosmeticId] or WHITE
	end
end

return WorldService
