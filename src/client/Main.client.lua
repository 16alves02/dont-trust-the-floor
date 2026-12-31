--!nonstrict
-- WAYFARER. client: HUD, inventory, crafting, building preview, visits.
-- Presentation and input only. The server decides every outcome.
-- Built for mouse, touch and gamepad: large targets, no hover-only actions.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local player = Players.LocalPlayer
local Shared = ReplicatedStorage:WaitForChild("WayfarerShared")
local Config = require(Shared:WaitForChild("Config"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local Logic = require(Shared:WaitForChild("Logic"))
local Systems = require(Shared:WaitForChild("Systems"))
local Remotes = ReplicatedStorage:WaitForChild("WayfarerRemotes")

local INK = Color3.fromRGB(24, 42, 46)
local PAPER = Color3.fromRGB(246, 240, 222)
local TEAL = Color3.fromRGB(38, 122, 120)
local TEAL_DARK = Color3.fromRGB(27, 90, 90)
local SAND = Color3.fromRGB(232, 216, 168)
local CORAL = Color3.fromRGB(232, 122, 90)
local GOLD = Color3.fromRGB(255, 196, 92)
local NORMAL_PALETTE = { INK = INK, PAPER = PAPER, TEAL = TEAL, TEAL_DARK = TEAL_DARK, SAND = SAND, CORAL = CORAL, GOLD = GOLD }
-- High contrast: black/white/yellow, never colour-alone meaning.
local CONTRAST_PALETTE = {
	INK = Color3.fromRGB(255, 255, 255),
	PAPER = Color3.fromRGB(0, 0, 0),
	TEAL = Color3.fromRGB(255, 220, 0),
	TEAL_DARK = Color3.fromRGB(255, 220, 0),
	SAND = Color3.fromRGB(40, 40, 40),
	CORAL = Color3.fromRGB(255, 140, 0),
	GOLD = Color3.fromRGB(0, 0, 0),
}
local function contrastOf(color)
	for name, normal in NORMAL_PALETTE do
		if color == normal then
			return CONTRAST_PALETTE[name]
		end
	end
	return color
end
-- Static UI registers here so the theme can swap without rebuilding;
-- dynamic panel rows are recreated from the palette on every refresh.
local themed = {}
local themeRegistering = true
local function theme(instance, property, normalColor)
	if themeRegistering then
		table.insert(themed, { instance = instance, property = property, normal = normalColor, contrast = contrastOf(normalColor) })
	end
end
local settings = Systems.defaultSettings()

local state = nil
local currentPanel = nil
local placingStructureId = nil
local placingRotation = 0
local ghost = nil
local removeMode = false
local tapMode = nil -- nil | "remove" | "rotate"

local gui = Instance.new("ScreenGui")
gui.Name = "WayfarerGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Responsive scaling: fixed-pixel UI shrinks on small phones instead of
-- overflowing or overlapping. Verified by layout math only; device
-- testing remains on the manual checklist.
local scalables = {}
-- cap keeps tall containers (menu, panels) on screen at 130% text size.
local function scalable(instance, cap)
	local scale = Instance.new("UIScale")
	scale.Parent = instance
	table.insert(scalables, { scale = scale, cap = cap })
	return instance
end
local function applyResponsiveScale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local factor = math.clamp(math.min(viewport.X / 1100, viewport.Y / 700), 0.55, 1) * settings.textScale
	for _, entry in scalables do
		entry.scale.Scale = if entry.cap then math.min(factor, entry.cap) else factor
	end
end

local function corner(instance, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 10)
	c.Parent = instance
	return c
end

local function label(parent, text, size, position, textSize, color, align)
	local l = Instance.new("TextLabel")
	l.Text = text
	l.Size = size
	l.Position = position
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.Gotham
	l.TextSize = textSize or 16
	l.TextColor3 = color or INK
	l.TextXAlignment = align or Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	l.TextWrapped = true
	l.Parent = parent
	theme(l, "TextColor3", l.TextColor3)
	return l
end

local function button(parent, text, size, position, bg)
	local b = Instance.new("TextButton")
	b.Text = text
	b.Size = size
	b.Position = position
	b.BackgroundColor3 = bg or TEAL
	b.TextColor3 = PAPER
	b.Font = Enum.Font.GothamBold
	b.TextSize = 16
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 10)
	theme(b, "BackgroundColor3", b.BackgroundColor3)
	theme(b, "TextColor3", b.TextColor3)
	return b
end

local function panel(name, title)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.new(0, 340, 0, 430)
	frame.AnchorPoint = Vector2.new(1, 0.5)
	frame.Position = UDim2.new(1, -16, 0.5, 0)
	frame.BackgroundColor3 = PAPER
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui
	theme(frame, "BackgroundColor3", PAPER)
	scalable(frame, 1.15)
	corner(frame, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = TEAL_DARK
	stroke.Thickness = 2
	stroke.Parent = frame
	theme(stroke, "Color", TEAL_DARK)
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(1, 0, 0, 6)
	stripe.BackgroundColor3 = TEAL
	stripe.BorderSizePixel = 0
	stripe.Parent = frame
	theme(stripe, "BackgroundColor3", TEAL)
	corner(stripe, 3)
	local titleLabel = label(frame, title, UDim2.new(1, -60, 0, 44), UDim2.new(0, 16, 0, 8), 20, INK)
	titleLabel.Font = Enum.Font.GothamBold
	local close = button(frame, "X", UDim2.new(0, 40, 0, 40), UDim2.new(1, -48, 0, 6), CORAL)
	close.MouseButton1Click:Connect(function()
		frame.Visible = false
		if currentPanel == frame then
			currentPanel = nil
		end
	end)
	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -24, 1, -64)
	list.Position = UDim2.new(0, 12, 0, 54)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 6
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.AutomaticCanvasSize = Enum.AutomaticSize.Y
	list.Parent = frame
	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 8)
	layout.Parent = list
	return frame, list
end

-- Loading overlay
local loading = Instance.new("Frame")
loading.Size = UDim2.new(1, 0, 1, 0)
loading.BackgroundColor3 = TEAL_DARK
loading.Parent = gui
theme(loading, "BackgroundColor3", TEAL_DARK)
label(loading, "WAYFARER.", UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0.38, 0), 44, PAPER, Enum.TextXAlignment.Center)
label(loading, "Charting your island...", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.38, 64), 18, SAND, Enum.TextXAlignment.Center)

-- HUD
local objectiveBar = Instance.new("Frame")
objectiveBar.Size = UDim2.new(1, -124, 0, 78)
objectiveBar.Position = UDim2.new(0, 112, 0, 12)
objectiveBar.BackgroundColor3 = INK
objectiveBar.BackgroundTransparency = 0.15
objectiveBar.Parent = gui
theme(objectiveBar, "BackgroundColor3", INK)
scalable(objectiveBar)
local objectiveBarStroke = Instance.new("UIStroke")
objectiveBarStroke.Color = TEAL_DARK
objectiveBarStroke.Thickness = 1.5
objectiveBarStroke.Parent = objectiveBar
theme(objectiveBarStroke, "Color", TEAL_DARK)
corner(objectiveBar, 12)
local accent = Instance.new("Frame")
accent.Size = UDim2.new(0, 6, 1, 0)
accent.BackgroundColor3 = GOLD
accent.BorderSizePixel = 0
accent.Parent = objectiveBar
theme(accent, "BackgroundColor3", GOLD)
corner(accent, 3)
local objectiveLabel = label(objectiveBar, "Objective", UDim2.new(1, -110, 0, 40), UDim2.new(0, 20, 0, 2), 15, PAPER)
objectiveLabel.Font = Enum.Font.GothamMedium
local tutorialLabel = label(objectiveBar, "", UDim2.new(1, -110, 0, 34), UDim2.new(0, 20, 0, 42), 13, SAND)
local tutorialDismiss = button(objectiveBar, "Got it", UDim2.new(0, 76, 0, 36), UDim2.new(1, -86, 0, 38), TEAL)
tutorialDismiss.Visible = false

local resourceBar = Instance.new("Frame")
resourceBar.Size = UDim2.new(1, -112, 0, 38)
resourceBar.Position = UDim2.new(0, 112, 0, 118)
resourceBar.BackgroundColor3 = PAPER
resourceBar.BackgroundTransparency = 0.08
resourceBar.Parent = gui
theme(resourceBar, "BackgroundColor3", PAPER)
scalable(resourceBar)
local resourceBarStroke = Instance.new("UIStroke")
resourceBarStroke.Color = TEAL_DARK
resourceBarStroke.Thickness = 1.5
resourceBarStroke.Parent = resourceBar
theme(resourceBarStroke, "Color", TEAL_DARK)
corner(resourceBar, 10)
local resourceLabel = label(resourceBar, "", UDim2.new(1, -16, 1, 0), UDim2.new(0, 16, 0, 0), 15, INK)

local compassBar = Instance.new("Frame")
compassBar.Size = UDim2.new(1, -112, 0, 34)
compassBar.Position = UDim2.new(0, 112, 0, 172)
compassBar.BackgroundColor3 = TEAL_DARK
compassBar.BackgroundTransparency = 0.1
compassBar.Parent = gui
theme(compassBar, "BackgroundColor3", TEAL_DARK)
scalable(compassBar)
local compassBarStroke = Instance.new("UIStroke")
compassBarStroke.Color = TEAL_DARK
compassBarStroke.Thickness = 1.5
compassBarStroke.Parent = compassBar
theme(compassBarStroke, "Color", TEAL_DARK)
corner(compassBar, 10)
local compassLabel = label(compassBar, "Compass", UDim2.new(1, -16, 1, 0), UDim2.new(0, 16, 0, 0), 14, PAPER)

local captionLabel = label(gui, "", UDim2.new(1, -560, 0, 36), UDim2.new(0, 112, 1, -224), 15, PAPER, Enum.TextXAlignment.Center)
captionLabel.BackgroundColor3 = INK
captionLabel.BackgroundTransparency = 0.35
captionLabel.Visible = false
theme(captionLabel, "BackgroundColor3", INK)
corner(captionLabel, 8)
local captionToken = 0
local cueFlash = Instance.new("Frame")
cueFlash.Size = UDim2.new(1, 0, 0, 6)
cueFlash.Position = UDim2.new(0, 0, 1, -6)
cueFlash.BackgroundColor3 = GOLD
cueFlash.BorderSizePixel = 0
cueFlash.Visible = false
cueFlash.Parent = gui
theme(cueFlash, "BackgroundColor3", GOLD)
local function showCaption(caption)
	if not caption or caption == "" then
		return
	end
	if settings.visualCues then
		cueFlash.Visible = true
		task.delay(0.6, function()
			cueFlash.Visible = false
		end)
	end
	if not settings.captions then
		return
	end
	captionToken += 1
	local token = captionToken
	captionLabel.Text = caption
	captionLabel.Visible = true
	task.delay(4, function()
		if captionToken == token then
			captionLabel.Visible = false
		end
	end)
end

local toast = label(gui, "", UDim2.new(1, -560, 0, 44), UDim2.new(0, 112, 1, -170), 17, PAPER, Enum.TextXAlignment.Center)
toast.BackgroundColor3 = INK
toast.BackgroundTransparency = 0.25
toast.Visible = false
theme(toast, "BackgroundColor3", INK)
corner(toast, 10)
local toastToken = 0
local function showToast(message)
	toastToken += 1
	local token = toastToken
	toast.Text = message
	toast.Visible = true
	task.delay(4, function()
		if toastToken == token then
			toast.Visible = false
		end
	end)
end

local inventoryPanel, inventoryList = panel("InventoryPanel", "Inventory")
local craftPanel, craftList = panel("CraftPanel", "Crafting")
local buildPanel, buildList = panel("BuildPanel", "Build")
local visitPanel, visitList = panel("VisitPanel", "Sail / Visits")
local journalPanel, journalList = panel("JournalPanel", "Journal & Missions")
local stylePanel, styleList = panel("StylePanel", "Style")
local settingsPanel, settingsList = panel("SettingsPanel", "Settings")
local helpPanel, helpList = panel("HelpPanel", "Help & Controls")
local panels = { inventoryPanel, craftPanel, buildPanel, visitPanel, journalPanel, stylePanel, settingsPanel, helpPanel }

local function togglePanel(target)
	for _, p in panels do
		p.Visible = p == target and not p.Visible
	end
	currentPanel = if target.Visible then target else nil
end

local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 76, 0, 472)
menu.AnchorPoint = Vector2.new(0, 0.5)
menu.Position = UDim2.new(0, 12, 0.5, 0)
menu.BackgroundTransparency = 1
menu.Parent = gui
scalable(menu, 1.1)
local menuLayout = Instance.new("UIListLayout")
menuLayout.Padding = UDim.new(0, 8)
menuLayout.Parent = menu

local function menuButton(text, target)
	local b = button(menu, text, UDim2.new(0, 72, 0, 52), UDim2.new(), TEAL)
	b.TextSize = 14
	local stroke = Instance.new("UIStroke")
	stroke.Color = PAPER
	stroke.Thickness = 1.5
	stroke.Transparency = 0.35
	stroke.Parent = b
	b.MouseButton1Click:Connect(function()
		togglePanel(target)
	end)
	return b
end
menuButton("Bag", inventoryPanel)
menuButton("Craft", craftPanel)
menuButton("Build", buildPanel)
menuButton("Sail", visitPanel)
menuButton("Journal", journalPanel)
menuButton("Style", stylePanel)
menuButton("Settings", settingsPanel)
menuButton("Help", helpPanel)

local homeButton = scalable(button(gui, "Home", UDim2.new(0, 92, 0, 52), UDim2.new(1, -12, 1, -12), TEAL_DARK))
homeButton.AnchorPoint = Vector2.new(1, 1)

-- Placement controls (visible while placing; touch friendly)
local placeBar = Instance.new("Frame")
placeBar.Size = UDim2.new(0, 380, 0, 64)
placeBar.AnchorPoint = Vector2.new(0.5, 1)
placeBar.Position = UDim2.new(0.5, 0, 1, -20)
placeBar.BackgroundColor3 = PAPER
placeBar.Visible = false
placeBar.Parent = gui
theme(placeBar, "BackgroundColor3", PAPER)
scalable(placeBar)
corner(placeBar, 12)
local confirmButton = button(placeBar, "Place here", UDim2.new(0, 150, 0, 48), UDim2.new(0, 8, 0, 8), TEAL)
local rotateButton = button(placeBar, "Rotate", UDim2.new(0, 100, 0, 48), UDim2.new(0, 166, 0, 8), TEAL_DARK)
local cancelButton = button(placeBar, "Cancel", UDim2.new(0, 100, 0, 48), UDim2.new(0, 274, 0, 8), CORAL)

themeRegistering = false

local function costText(cost)
	local parts = {}
	for _, itemId in Config.ItemOrder do
		if cost[itemId] then
			table.insert(parts, string.format("%d %s", cost[itemId], Config.Items[itemId].name))
		end
	end
	return table.concat(parts, ", ")
end

local function clearList(list)
	for _, child in list:GetChildren() do
		if child:IsA("Frame") or child:IsA("TextButton") or child:IsA("TextLabel") then
			child:Destroy()
		end
	end
end

local function row(list, height)
	local frame = Instance.new("Frame")
	frame.Size = UDim2.new(1, -8, 0, height)
	frame.BackgroundColor3 = SAND
	frame.BackgroundTransparency = 0.45
	frame.Parent = list
	corner(frame, 10)
	return frame
end

local function invoke(remoteName, ...)
	local ok, result = pcall(function(...)
		return Remotes:WaitForChild(remoteName):InvokeServer(...)
	end, ...)
	if not ok then
		showToast("Something went wrong. Try again.")
		return nil
	end
	if type(result) == "table" and result.message then
		showToast(result.message)
	elseif type(result) == "table" and result.ok == false and result.code then
		showToast(Systems.friendlyError(result.code))
	end
	return result
end

local refreshPanels
local function refreshHud()
	if not state then
		return
	end
	objectiveLabel.Text = "Objective: " .. state.objective
	if state.tutorial then
		tutorialLabel.Text = "Next step: " .. state.tutorial.text
		tutorialDismiss.Visible = true
	else
		tutorialLabel.Text = ""
		tutorialDismiss.Visible = false
	end
	local parts = {}
	for _, itemId in { "driftwood", "stone", "fiber", "plank", "rope", "brick", "lantern", "copper", "herb", "shell", "fish" } do
		table.insert(parts, string.format("%s %d", Config.Items[itemId].name, state.inventory[itemId] or 0))
	end
	resourceLabel.Text = table.concat(parts, "   ")
end

local function stopPlacing()
	placingStructureId = nil
	removeMode = false
	tapMode = nil
	placeBar.Visible = false
	if ghost then
		ghost:Destroy()
		ghost = nil
	end
end

local function startPlacing(structureId)
	stopPlacing()
	placingStructureId = structureId
	placingRotation = 0
	local def = Config.Structures[structureId]
	ghost = Instance.new("Part")
	ghost.Name = "PlacementGhost"
	ghost.Size = Vector3.new(def.footprint * 2, def.height, def.footprint * 2)
	ghost.Color = TEAL
	ghost.Transparency = 0.45
	ghost.Anchored = true
	ghost.CanCollide = false
	ghost.CanQuery = false
	ghost.Parent = Workspace
	local billboard = Instance.new("BillboardGui")
	billboard.Name = "GhostLabel"
	billboard.Size = UDim2.new(0, 160, 0, 36)
	billboard.StudsOffset = Vector3.new(0, def.height / 2 + 2, 0)
	billboard.AlwaysOnTop = true
	billboard.Parent = ghost
	local ghostText = Instance.new("TextLabel")
	ghostText.Name = "Text"
	ghostText.Size = UDim2.new(1, 0, 1, 0)
	ghostText.BackgroundColor3 = INK
	ghostText.BackgroundTransparency = 0.25
	ghostText.TextColor3 = PAPER
	ghostText.Font = Enum.Font.GothamBold
	ghostText.TextSize = 15
	ghostText.Text = "OK to build"
	ghostText.Parent = billboard
	placeBar.Visible = true
	confirmButton.Text = "Place here"
	showToast("Aim at the ground, then tap Place here. R rotates.")
	for _, p in panels do
		p.Visible = false
	end
end

local function ghostLocalPosition()
	-- The ghost tracks the pointer ray; the server converts local coords
	-- against the player's own island, so we send offsets from the island
	-- origin derived from the character's island slot position.
	local camera = Workspace.CurrentCamera
	if not camera then
		return nil
	end
	local mousePos = UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(mousePos.X, mousePos.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local character = player.Character
	params.FilterDescendantsInstances = if character then { character, ghost } else { ghost }
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300, params)
	if not hit then
		return nil
	end
	return hit.Position
end

local function islandOrigin()
	-- Islands sit at slot * 500 on X. The nearest slot to the character is
	-- the island being viewed; placement only succeeds on the player's own.
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not root then
		return Vector3.zero
	end
	local slot = math.floor(root.Position.X / Config.IslandSpacing + 0.5)
	return Vector3.new(slot * Config.IslandSpacing, 0, 0)
end

local function updateGhost()
	if not ghost or not placingStructureId then
		return
	end
	local worldPos = ghostLocalPosition()
	if not worldPos then
		return
	end
	local origin = islandOrigin()
	local localX = Logic.snap(worldPos.X - origin.X, Config.GridSize)
	local localZ = Logic.snap(worldPos.Z - origin.Z, Config.GridSize)
	local def = Config.Structures[placingStructureId]
	ghost.CFrame = CFrame.new(origin + Vector3.new(localX, def.height / 2 + 0.3, localZ))
		* CFrame.Angles(0, math.rad(placingRotation), 0)
	-- Full server rules, previewed locally: reason in words, not just colour.
	local placements = if state and state.placements then state.placements else {}
	local check = Logic.checkPlacement(
		Config.Structures, placements, placingStructureId, localX, localZ,
		placingRotation, Config.BuildBounds, Config.GridSize, Config.MaxPlacements
	)
	local affordable = not state or Logic.canAfford(state.inventory, def.cost)
	local okHere = check.ok and affordable
	ghost.Color = if okHere then TEAL else CORAL
	ghost.Transparency = if settings.reduceMotion then 0.45 else 0.4 + 0.12 * math.sin(os.clock() * 4)
	local billboard = ghost:FindFirstChild("GhostLabel")
	local ghostText = billboard and billboard:FindFirstChild("Text")
	if ghostText then
		ghostText.Text = if not check.ok then Systems.friendlyError(check.code)
			elseif not affordable then "Missing materials"
			else "OK to build"
	end
	ghost:SetAttribute("LocalX", localX)
	ghost:SetAttribute("LocalZ", localZ)
end

confirmButton.MouseButton1Click:Connect(function()
	if not placingStructureId or not ghost then
		return
	end
	local x = ghost:GetAttribute("LocalX")
	local z = ghost:GetAttribute("LocalZ")
	if x == nil or z == nil then
		showToast("Aim at the ground on your island first.")
		return
	end
	local result = invoke("PlaceStructure", placingStructureId, x, z, placingRotation)
	if result and result.ok then
		-- Stay in placement mode for paths/fences; Cancel exits.
		showToast("Placed. Tap Cancel when you are done building.")
	end
end)
rotateButton.MouseButton1Click:Connect(function()
	placingRotation = (placingRotation + 90) % 360
end)
cancelButton.MouseButton1Click:Connect(stopPlacing)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R and placingStructureId then
		placingRotation = (placingRotation + 90) % 360
	elseif input.KeyCode == Enum.KeyCode.Escape then
		stopPlacing()
	elseif input.KeyCode == Enum.KeyCode.B then
		togglePanel(buildPanel)
	elseif input.KeyCode == Enum.KeyCode.I then
		togglePanel(inventoryPanel)
	elseif input.KeyCode == Enum.KeyCode.C then
		togglePanel(craftPanel)
	elseif input.KeyCode == Enum.KeyCode.J then
		togglePanel(journalPanel)
	elseif input.KeyCode == Enum.KeyCode.M then
		togglePanel(visitPanel)
	elseif input.KeyCode == Enum.KeyCode.H then
		togglePanel(helpPanel)
	elseif input.KeyCode == Enum.KeyCode.Z then
		invoke("UndoBuild")
	elseif input.KeyCode == Enum.KeyCode.V then
		invoke("Wave")
	end
end)

-- Remove mode: tap a structure you own.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not tapMode then
		return
	end
	if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
		return
	end
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local pos = if input.UserInputType == Enum.UserInputType.Touch
		then Vector2.new(input.Position.X, input.Position.Y)
		else UserInputService:GetMouseLocation()
	local ray = camera:ViewportPointToRay(pos.X, pos.Y)
	local hit = Workspace:Raycast(ray.Origin, ray.Direction * 300)
	if hit and hit.Instance then
		local placementId = hit.Instance:GetAttribute("PlacementId")
		local ownerId = hit.Instance:GetAttribute("OwnerUserId")
		if placementId and (ownerId == nil or ownerId == player.UserId) then
			if tapMode == "rotate" then
				invoke("RotateStructure", placementId)
			else
				invoke("RemoveStructure", placementId)
			end
		else
			showToast("That is not one of your structures.")
		end
	end
end)

homeButton.MouseButton1Click:Connect(function()
	invoke("VisitIsland", player.UserId)
end)

refreshPanels = function()
	if not state then
		return
	end
	-- Inventory
	clearList(inventoryList)
	for _, itemId in Config.ItemOrder do
		local def = Config.Items[itemId]
		local frame = row(inventoryList, 56)
		label(frame, def.name, UDim2.new(0, 170, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
		label(frame, def.description, UDim2.new(1, -90, 0, 24), UDim2.new(0, 12, 0, 28), 13, TEAL_DARK)
		label(frame, tostring(state.inventory[itemId] or 0), UDim2.new(0, 60, 1, 0), UDim2.new(1, -72, 0, 0), 22, INK, Enum.TextXAlignment.Right)
	end
	-- Crafting
	clearList(craftList)
	for _, recipeId in Config.RecipeOrder do
		local recipe = Config.Recipes[recipeId]
		local frame = row(craftList, 64)
		label(frame, recipe.name, UDim2.new(0, 170, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
		local missing = Systems.missingMaterials(state.inventory, recipe.cost, Config.ItemOrder)
		local needsText = "Needs " .. costText(recipe.cost)
		if #missing > 0 then
			local parts = {}
			for _, entry in missing do
				table.insert(parts, string.format("%s %d/%d", Config.Items[entry.itemId].name, entry.have, entry.need))
			end
			needsText = "Still need " .. table.concat(parts, ", ")
		end
		label(frame, needsText, UDim2.new(1, -190, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local affordable = Logic.canAfford(state.inventory, recipe.cost)
		local maxBatch = Systems.maxCraftable(
			state.inventory, recipe.cost, recipe.output, recipe.outputAmount,
			Config.Items[recipe.output].maxStack, Config.CraftBatchMax
		)
		local craftButton = button(frame, "Craft", UDim2.new(0, 76, 0, 44), UDim2.new(1, -172, 0, 10), if affordable then TEAL else Color3.fromRGB(150, 150, 144))
		craftButton.MouseButton1Click:Connect(function()
			invoke("Craft", recipeId, 1)
		end)
		local batchButton = button(
			frame,
			string.format("x%d", math.max(1, math.min(5, maxBatch))),
			UDim2.new(0, 76, 0, 44),
			UDim2.new(1, -88, 0, 10),
			if maxBatch > 1 then TEAL_DARK else Color3.fromRGB(150, 150, 144)
		)
		batchButton.MouseButton1Click:Connect(function()
			invoke("Craft", recipeId, math.max(1, math.min(5, maxBatch)))
		end)
	end
	-- Lighthouse shortcut inside crafting panel
	local lighthouseFrame = row(craftList, 76)
	local stage = state.lighthouseStage
	if stage < #Config.LighthouseStages then
		local nextStage = Config.LighthouseStages[stage + 1]
		label(lighthouseFrame, "Lighthouse: " .. nextStage.name, UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		local tracker = {}
		for _, itemId in Config.ItemOrder do
			if nextStage.cost[itemId] then
				table.insert(tracker, string.format("%s %d/%d", Config.Items[itemId].name, state.inventory[itemId] or 0, nextStage.cost[itemId]))
			end
		end
		label(lighthouseFrame, table.concat(tracker, "   ") .. "  (at the lighthouse door)", UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	else
		label(lighthouseFrame, "Lighthouse restored", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		label(lighthouseFrame, "The light guides every wayfarer home.", UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	end
	-- Building
	clearList(buildList)
	local orderedStructures = {}
	for _, structureId in Config.StructureOrder do
		if state.favoriteStructures and state.favoriteStructures[structureId] then
			table.insert(orderedStructures, structureId)
		end
	end
	for _, structureId in Config.StructureOrder do
		if not (state.favoriteStructures and state.favoriteStructures[structureId]) then
			table.insert(orderedStructures, structureId)
		end
	end
	for _, structureId in orderedStructures do
		local def = Config.Structures[structureId]
		local isFavorite = state.favoriteStructures and state.favoriteStructures[structureId]
		local frame = row(buildList, 64)
		label(frame, (if isFavorite then "★ " else "") .. def.name, UDim2.new(0, 180, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
		label(frame, costText(def.cost), UDim2.new(1, -190, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local favButton = button(frame, if isFavorite then "★" else "☆", UDim2.new(0, 52, 0, 44), UDim2.new(1, -148, 0, 10), if isFavorite then GOLD else TEAL_DARK)
		favButton.MouseButton1Click:Connect(function()
			invoke("ToggleFavorite", structureId)
		end)
		local buildButton = button(frame, "Build", UDim2.new(0, 84, 0, 44), UDim2.new(1, -88, 0, 10), TEAL)
		buildButton.MouseButton1Click:Connect(function()
			startPlacing(structureId)
		end)
	end
	local undoFrame = row(buildList, 64)
	label(undoFrame, "Undo last build", UDim2.new(0, 200, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(undoFrame, "Within 30 seconds, full refund. Key: Z", UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
	local undoButton = button(undoFrame, "Undo", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), TEAL_DARK)
	undoButton.MouseButton1Click:Connect(function()
		invoke("UndoBuild")
	end)
	local rotateFrame = row(buildList, 64)
	label(rotateFrame, "Rotate a structure", UDim2.new(0, 200, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(rotateFrame, "Tap one of yours to turn it 90 degrees.", UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
	local rotateModeButton = button(rotateFrame, if tapMode == "rotate" then "Stop" else "Rotate", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), TEAL_DARK)
	rotateModeButton.MouseButton1Click:Connect(function()
		tapMode = if tapMode == "rotate" then nil else "rotate"
		removeMode = false
		placeBar.Visible = tapMode ~= nil
		confirmButton.Text = "Tap a structure"
		showToast(if tapMode then "Tap one of your structures to rotate it." else "Rotate mode off.")
		refreshPanels()
	end)
	local removeFrame = row(buildList, 64)
	label(removeFrame, "Remove a structure", UDim2.new(0, 200, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(removeFrame, "Half the materials come back.", UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
	local removeButton = button(removeFrame, if removeMode then "Stop" else "Remove", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), CORAL)
	removeButton.MouseButton1Click:Connect(function()
		removeMode = not removeMode
		tapMode = if removeMode then "remove" else nil
		placeBar.Visible = removeMode
		confirmButton.Text = "Tap a structure"
		showToast(if removeMode then "Tap one of your structures to remove it." else "Remove mode off.")
		refreshPanels()
	end)
	-- Visits
	clearList(visitList)
	local expeditionFrame = row(visitList, 72)
	label(expeditionFrame, "Verdant Reach expedition", UDim2.new(1, -120, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(expeditionFrame, if state.lighthouseStage >= Config.Expedition.unlockStage then "Copper, herbs and ruins await." else "Restore the lighthouse base to open this route.", UDim2.new(1, -120, 0, 30), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
	local expeditionButton = button(expeditionFrame, "Sail", UDim2.new(0, 84, 0, 48), UDim2.new(1, -96, 0, 12), TEAL)
	expeditionButton.MouseButton1Click:Connect(function()
		local result = invoke("SailExpedition")
		if result and result.ok then
			visitPanel.Visible = false
		end
	end)
	local permFrame = row(visitList, 108)
	label(permFrame, "Your island", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
	local visitsToggle = button(
		permFrame,
		if state.allowVisits then "Visitors: allowed" else "Visitors: closed",
		UDim2.new(1, -24, 0, 34),
		UDim2.new(0, 12, 0, 32),
		if state.allowVisits then TEAL else CORAL
	)
	visitsToggle.MouseButton1Click:Connect(function()
		invoke("SetPermissions", not state.allowVisits, state.allowHelp)
	end)
	local helpToggle = button(
		permFrame,
		if state.allowHelp then "Guest help: on" else "Guest help: off",
		UDim2.new(1, -24, 0, 34),
		UDim2.new(0, 12, 0, 70),
		if state.allowHelp then TEAL else TEAL_DARK
	)
	helpToggle.MouseButton1Click:Connect(function()
		invoke("SetPermissions", state.allowVisits, not state.allowHelp)
	end)
	local signFrame = row(visitList, 104)
	label(signFrame, "Your island sign", UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 2), 16, INK)
	local signBox = Instance.new("TextBox")
	signBox.Size = UDim2.new(1, -116, 0, 38)
	signBox.Position = UDim2.new(0, 12, 0, 30)
	signBox.BackgroundColor3 = PAPER
	signBox.TextColor3 = INK
	signBox.Font = Enum.Font.Gotham
	signBox.TextSize = 14
	signBox.Text = state.islandSign or ""
	signBox.PlaceholderText = "A short welcome (48 characters)"
	signBox.ClearTextOnFocus = false
	signBox.Parent = signFrame
	corner(signBox, 8)
	local signButton = button(signFrame, "Save", UDim2.new(0, 80, 0, 38), UDim2.new(1, -92, 0, 30), TEAL)
	signButton.MouseButton1Click:Connect(function()
		invoke("SetSign", signBox.Text)
	end)
	local waveButton = button(signFrame, "Wave to nearby wayfarers (V)", UDim2.new(1, -24, 0, 30), UDim2.new(0, 12, 0, 72), TEAL_DARK)
	waveButton.MouseButton1Click:Connect(function()
		invoke("Wave")
	end)
	for _, entry in state.directory do
		if entry.userId ~= player.UserId then
			local isBlocked = state.blockedUserIds and state.blockedUserIds[tostring(entry.userId)]
			local frame = row(visitList, 84)
			label(frame, entry.name, UDim2.new(0, 180, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local whereText = if entry.allowVisits then "Receiving visitors" else "Not receiving visitors"
			if root and entry.slot then
				local targetX = entry.slot * Config.IslandSpacing
				local bearing = Systems.bearingDeg(root.Position.X, root.Position.Z, targetX, 58)
				local distance = math.sqrt((targetX - root.Position.X) ^ 2 + (58 - root.Position.Z) ^ 2)
				whereText ..= string.format(" · %s · %s", Systems.cardinal(bearing), Systems.distanceText(distance))
			end
			label(frame, whereText, UDim2.new(1, -190, 0, 24), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
			if entry.sign and entry.sign ~= "" then
				label(frame, '"' .. entry.sign .. '"', UDim2.new(1, -190, 0, 24), UDim2.new(0, 12, 0, 54), 13, INK)
			end
			local sailButton = button(frame, "Sail", UDim2.new(0, 84, 0, 40), UDim2.new(1, -96, 0, 6), if entry.allowVisits and not isBlocked then TEAL else Color3.fromRGB(150, 150, 144))
			sailButton.MouseButton1Click:Connect(function()
				local result = invoke("VisitIsland", entry.userId)
				if result and result.ok then
					visitPanel.Visible = false
				end
			end)
			local blockButton = button(frame, if isBlocked then "Unblock" else "Block", UDim2.new(0, 84, 0, 32), UDim2.new(1, -96, 0, 48), if isBlocked then TEAL_DARK else CORAL)
			blockButton.TextSize = 13
			blockButton.MouseButton1Click:Connect(function()
				invoke("ToggleBlock", entry.userId)
			end)
		end
	end
	if #state.directory <= 1 then
		local frame = row(visitList, 56)
		label(frame, "No other wayfarers in this server yet. Invite a friend to test visits.", UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), 14, INK)
	end
	-- Journal and missions
	clearList(journalList)
	local statsFrame = row(journalList, 92)
	local foundCount = 0
	for _ in state.discoveries or {} do
		foundCount += 1
	end
	label(statsFrame, "Your voyage so far", UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 2), 16, INK)
	label(
		statsFrame,
		string.format(
			"Played %s · Gathered %d · Crafted %d · Built %d\nFish %d · Sails %d · Waves %d · Journal %d%% (%d/%d)",
			Systems.formatPlaytime(state.stats.playtimeSeconds or 0),
			state.stats.gathered or 0, state.stats.crafted or 0, state.stats.built or 0,
			state.stats.fishCaught or 0, state.stats.visitsMade or 0, state.stats.wavesSent or 0,
			Systems.completionPercent(foundCount, #Config.DiscoveryOrder), foundCount, #Config.DiscoveryOrder
		),
		UDim2.new(1, -24, 0, 56),
		UDim2.new(0, 12, 0, 30),
		13,
		TEAL_DARK
	)
	local dailyHeader = row(journalList, 52)
	label(dailyHeader, "Today's gentle goals", UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 2), 16, INK)
	label(dailyHeader, "No streaks, no pressure. They simply refresh tomorrow.", UDim2.new(1, -24, 0, 22), UDim2.new(0, 12, 0, 28), 12, TEAL_DARK)
	for _, goal in state.dailyGoals or {} do
		local frame = row(journalList, 62)
		label(frame, goal.title, UDim2.new(1, -120, 0, 28), UDim2.new(0, 12, 0, 2), 15, INK)
		label(frame, string.format("%d / %d · reward %s", goal.progress, goal.target, costText(goal.reward)), UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local claimButton = button(frame, if goal.claimed then "Done" else "Claim", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 9), if goal.claimed then Color3.fromRGB(150, 150, 144) elseif goal.progress >= goal.target then TEAL else TEAL_DARK)
		claimButton.MouseButton1Click:Connect(function()
			invoke("ClaimDaily", goal.id)
		end)
	end
	local function missionProgress(mission)
		if mission.kind == "discoveries" then
			local count = 0
			for _ in state.discoveries or {} do
				count += 1
			end
			return count
		elseif mission.kind == "lighthouseStage" then
			return state.lighthouseStage
		else
			return (state.stats and state.stats[mission.kind]) or 0
		end
	end
	for _, missionId in Config.MissionOrder do
		local mission = Config.Missions[missionId]
		local progress = missionProgress(mission)
		local claimed = state.claimedMissions and state.claimedMissions[missionId]
		local frame = row(journalList, 62)
		label(frame, mission.title, UDim2.new(1, -120, 0, 28), UDim2.new(0, 12, 0, 2), 15, INK)
		label(frame, string.format("%d / %d", math.min(progress, mission.target), mission.target), UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local claimButton = button(frame, if claimed then "Done" else "Claim", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 9), if claimed then Color3.fromRGB(150, 150, 144) elseif progress >= mission.target then TEAL else TEAL_DARK)
		claimButton.MouseButton1Click:Connect(function()
			invoke("ClaimMission", missionId)
		end)
	end
	for _, discoveryId in Config.DiscoveryOrder do
		local def = Config.Discoveries[discoveryId]
		local found = state.discoveries and state.discoveries[discoveryId]
		local frame = row(journalList, 62)
		label(frame, if found then def.title else "Undiscovered", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 15, INK)
		label(frame, if found then def.text else "Keep exploring. The archipelago remembers.", UDim2.new(1, -24, 0, 30), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	end
	-- Settings (persisted server-side, validated by Systems.sanitizeSettings)
	clearList(settingsList)
	local function settingRow(title, description, buttonText, onClick)
		local frame = row(settingsList, 72)
		label(frame, title, UDim2.new(1, -140, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		label(frame, description, UDim2.new(1, -140, 0, 36), UDim2.new(0, 12, 0, 30), 12, TEAL_DARK)
		local b = button(frame, buttonText, UDim2.new(0, 116, 0, 48), UDim2.new(1, -128, 0, 12), TEAL)
		b.TextSize = 14
		b.MouseButton1Click:Connect(onClick)
	end
	local function saveSettings(changes)
		local nextSettings = {
			textScale = settings.textScale,
			highContrast = settings.highContrast,
			reduceMotion = settings.reduceMotion,
			captions = settings.captions,
			visualCues = settings.visualCues,
		}
		for key, value in changes do
			nextSettings[key] = value
		end
		applySettings(nextSettings)
		invoke("SetSettings", nextSettings)
	end
	settingRow("Text size", "Scales every panel and label.", string.format("%d%%", math.floor(settings.textScale * 100 + 0.5)), function()
		saveSettings({ textScale = Systems.nextTextScale(settings.textScale) })
	end)
	settingRow("High contrast", "Black, white and yellow interface.", if settings.highContrast then "On" else "Off", function()
		saveSettings({ highContrast = not settings.highContrast })
	end)
	settingRow("Reduce motion", "Stops pulsing previews and flashes.", if settings.reduceMotion then "On" else "Off", function()
		saveSettings({ reduceMotion = not settings.reduceMotion })
	end)
	settingRow("Captions", "Text for splashes, chimes and waves.", if settings.captions then "On" else "Off", function()
		saveSettings({ captions = not settings.captions })
	end)
	settingRow("Visual cues", "A light bar when something happens.", if settings.visualCues then "On" else "Off", function()
		saveSettings({ visualCues = not settings.visualCues })
	end)
	settingRow("Reset settings", "Back to the defaults.", "Reset", function()
		saveSettings(Systems.defaultSettings())
	end)
	-- Help & controls
	clearList(helpList)
	local helpLines = {
		{ "Gather", "Walk close and hold the prompt. Nodes regrow after a while." },
		{ "Craft & build", "Craft menu makes materials; Build places them. Z undoes a fresh build." },
		{ "Lighthouse", "Restore it in three stages at its door. Stage one opens Verdant Reach." },
		{ "Sail & visit", "Use the dock or Sail menu. Owners can close visits or block anyone." },
		{ "Fishing", "At your dock. Three misses in a row and the next cast always catches." },
		{ "Keys", "I bag · C craft · B build · M sail · J journal · H help · R rotate · V wave · Z undo" },
		{ "Touch & gamepad", "Every action is a large button; nothing needs hover or a keyboard." },
		{ "Accessibility", "Settings has text size, high contrast, captions and reduced motion." },
		{ "Saving", "Your island saves automatically. If saving is unavailable, you are told." },
	}
	for _, line in helpLines do
		local frame = row(helpList, 64)
		label(frame, line[1], UDim2.new(1, -24, 0, 26), UDim2.new(0, 12, 0, 2), 16, INK)
		label(frame, line[2], UDim2.new(1, -24, 0, 34), UDim2.new(0, 12, 0, 28), 13, TEAL_DARK)
	end
	-- Style / cosmetics. Premium items are proposals, not purchasable.
	clearList(styleList)
	for _, cosmeticId in Catalog.CosmeticOrder do
		local def = Catalog.Cosmetics[cosmeticId]
		local owned = state.ownedCosmetics and state.ownedCosmetics[cosmeticId]
		local equipped = state.equippedCosmetic == cosmeticId
		local frame = row(styleList, 72)
		label(frame, def.name, UDim2.new(1, -120, 0, 28), UDim2.new(0, 12, 0, 2), 15, INK)
		local sourceText = if owned then "Owned" elseif def.source == "earnable" then "Earnable in game" else "Premium, coming later"
		label(frame, sourceText .. " · " .. def.description, UDim2.new(1, -120, 0, 36), UDim2.new(0, 12, 0, 30), 12, TEAL_DARK)
		if owned then
			local equipButton = button(frame, if equipped then "Equipped" else "Equip", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 14), if equipped then TEAL_DARK else TEAL)
			equipButton.MouseButton1Click:Connect(function()
				invoke("EquipCosmetic", if equipped then nil else cosmeticId)
			end)
		end
	end
end

local function applySettings(newSettings)
	settings = Systems.sanitizeSettings(newSettings)
	local palette = if settings.highContrast then CONTRAST_PALETTE else NORMAL_PALETTE
	INK, PAPER, TEAL, TEAL_DARK, SAND, CORAL, GOLD =
		palette.INK, palette.PAPER, palette.TEAL, palette.TEAL_DARK, palette.SAND, palette.CORAL, palette.GOLD
	for _, entry in themed do
		entry.instance[entry.property] = if settings.highContrast then entry.contrast else entry.normal
	end
	applyResponsiveScale()
	if state then
		refreshPanels()
	end
end

tutorialDismiss.MouseButton1Click:Connect(function()
	invoke("DismissTutorial")
end)

-- Compass + objective marker, updated a few times a second.
task.spawn(function()
	while true do
		task.wait(0.25)
		local camera = Workspace.CurrentCamera
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if camera and root and state then
			local look = camera.CFrame.LookVector
			local yaw = Systems.bearingDeg(0, 0, look.X, look.Z)
			local targetName, targetPos
			if state.currentOwnerId == 0 then
				targetName = "Return dock"
				targetPos = Vector3.new(Config.Expedition.origin.x, 0, Config.Expedition.origin.z + 58)
			else
				local islandSlot = state.slot or 0
				for _, entry in state.directory or {} do
					if entry.userId == state.currentOwnerId and entry.slot then
						islandSlot = entry.slot
					end
				end
				if state.currentOwnerId == player.UserId and state.lighthouseStage < #Config.LighthouseStages then
					targetName = "Lighthouse"
					targetPos = Vector3.new(islandSlot * Config.IslandSpacing, 0, -48)
				else
					targetName = "Dock"
					targetPos = Vector3.new(islandSlot * Config.IslandSpacing, 0, 58)
				end
			end
			local bearing = Systems.bearingDeg(root.Position.X, root.Position.Z, targetPos.X, targetPos.Z)
			local arrow, words = Systems.relativeDirection(yaw, bearing)
			local distance = (Vector3.new(root.Position.X, 0, root.Position.Z) - targetPos).Magnitude
			compassLabel.Text = string.format(
				"Facing %s   ·   %s %s %s   ·   %s",
				Systems.cardinal(yaw), targetName, arrow, words, Systems.distanceText(distance)
			)
		end
	end
end)

local function applyState(newState)
	if type(newState) ~= "table" then
		return
	end
	state = newState
	loading.Visible = false
	if newState.settings then
		applySettings(newState.settings)
	end
	refreshHud()
	refreshPanels()
end

Remotes:WaitForChild("StateUpdated").OnClientEvent:Connect(applyState)
Remotes:WaitForChild("Notify").OnClientEvent:Connect(function(message, caption)
	showToast(message)
	showCaption(caption)
end)
Remotes:WaitForChild("OpenVisits").OnClientEvent:Connect(function()
	if not visitPanel.Visible then
		togglePanel(visitPanel)
	end
end)

applyResponsiveScale()
if Workspace.CurrentCamera then
	Workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(applyResponsiveScale)
end

local loadingLabel = loading:FindFirstChildOfClass("TextLabel")
task.delay(20, function()
	if not state then
		showToast("Still charting... if this does not clear, please rejoin the server.")
	end
end)

task.spawn(function()
	while not state do
		local ok, result = pcall(function()
			return Remotes:WaitForChild("RequestState"):InvokeServer()
		end)
		if ok and result then
			applyState(result)
			break
		end
		task.wait(1)
	end
end)

game:GetService("RunService").RenderStepped:Connect(updateGhost)
