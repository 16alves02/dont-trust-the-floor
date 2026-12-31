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
local Remotes = ReplicatedStorage:WaitForChild("WayfarerRemotes")

local INK = Color3.fromRGB(24, 42, 46)
local PAPER = Color3.fromRGB(246, 240, 222)
local TEAL = Color3.fromRGB(38, 122, 120)
local TEAL_DARK = Color3.fromRGB(27, 90, 90)
local SAND = Color3.fromRGB(232, 216, 168)
local CORAL = Color3.fromRGB(232, 122, 90)
local GOLD = Color3.fromRGB(255, 196, 92)

local state = nil
local currentPanel = nil
local placingStructureId = nil
local placingRotation = 0
local ghost = nil
local removeMode = false
local inventoryFilter = "all"
local textScaleBoost = 1

local gui = Instance.new("ScreenGui")
gui.Name = "WayfarerGui"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

-- Responsive scaling: fixed-pixel UI shrinks on small phones instead of
-- overflowing or overlapping. Verified by layout math only; device
-- testing remains on the manual checklist.
local scalables = {}
local function scalable(instance)
	local scale = Instance.new("UIScale")
	scale.Parent = instance
	table.insert(scalables, scale)
	return instance
end
local function applyResponsiveScale()
	local camera = Workspace.CurrentCamera
	if not camera then
		return
	end
	local viewport = camera.ViewportSize
	local factor = math.clamp(math.min(viewport.X / 1100, viewport.Y / 700), 0.55, 1)
	for _, scale in scalables do
		scale.Scale = factor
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
	return b
end

local function panel(name, title)
	local frame = Instance.new("Frame")
	frame.Name = name
	frame.Size = UDim2.new(0, 340, 0, 430)
	frame.Position = UDim2.new(1, -356, 0.5, -215)
	frame.BackgroundColor3 = PAPER
	frame.BorderSizePixel = 0
	frame.Visible = false
	frame.Parent = gui
	scalable(frame)
	corner(frame, 14)
	local stroke = Instance.new("UIStroke")
	stroke.Color = TEAL_DARK
	stroke.Thickness = 2
	stroke.Parent = frame
	local stripe = Instance.new("Frame")
	stripe.Size = UDim2.new(1, 0, 0, 6)
	stripe.BackgroundColor3 = TEAL
	stripe.BorderSizePixel = 0
	stripe.Parent = frame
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
label(loading, "WAYFARER.", UDim2.new(1, 0, 0, 60), UDim2.new(0, 0, 0.38, 0), 44, PAPER, Enum.TextXAlignment.Center)
label(loading, "Charting your island...", UDim2.new(1, 0, 0, 30), UDim2.new(0, 0, 0.38, 64), 18, SAND, Enum.TextXAlignment.Center)

-- HUD
local objectiveBar = Instance.new("Frame")
objectiveBar.Size = UDim2.new(0.92, 0, 0, 54)
objectiveBar.Position = UDim2.new(0.04, 0, 0, 12)
objectiveBar.BackgroundColor3 = INK
objectiveBar.BackgroundTransparency = 0.15
objectiveBar.Parent = gui
scalable(objectiveBar)
corner(objectiveBar, 12)
local accent = Instance.new("Frame")
accent.Size = UDim2.new(0, 6, 1, 0)
accent.BackgroundColor3 = GOLD
accent.BorderSizePixel = 0
accent.Parent = objectiveBar
corner(accent, 3)
local objectiveLabel = label(objectiveBar, "Objective", UDim2.new(1, -36, 1, 0), UDim2.new(0, 20, 0, 0), 15, PAPER)
objectiveLabel.Font = Enum.Font.GothamMedium

local resourceBar = Instance.new("Frame")
resourceBar.Size = UDim2.new(0.92, 0, 0, 38)
resourceBar.Position = UDim2.new(0.04, 0, 0, 72)
resourceBar.BackgroundColor3 = PAPER
resourceBar.BackgroundTransparency = 0.08
resourceBar.Parent = gui
scalable(resourceBar)
corner(resourceBar, 10)
local resourceLabel = label(resourceBar, "", UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), 15, INK, Enum.TextXAlignment.Center)

local toast = label(gui, "", UDim2.new(0.9, 0, 0, 44), UDim2.new(0.05, 0, 1, -170), 17, PAPER, Enum.TextXAlignment.Center)
toast.BackgroundColor3 = INK
toast.BackgroundTransparency = 0.25
toast.Visible = false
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
local panels = { inventoryPanel, craftPanel, buildPanel, visitPanel, journalPanel, stylePanel }

local function togglePanel(target)
	for _, p in panels do
		p.Visible = p == target and not p.Visible
	end
	currentPanel = if target.Visible then target else nil
end

local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 76, 0, 444)
menu.Position = UDim2.new(0, 12, 0.5, -222)
menu.BackgroundTransparency = 1
menu.Parent = gui
scalable(menu)
local menuLayout = Instance.new("UIListLayout")
menuLayout.Padding = UDim.new(0, 10)
menuLayout.Parent = menu

local function menuButton(text, target)
	local b = button(menu, text, UDim2.new(0, 72, 0, 64), UDim2.new(), TEAL)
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

local homeButton = scalable(button(gui, "Home", UDim2.new(0, 92, 0, 52), UDim2.new(1, -104, 1, -64), TEAL_DARK))

-- Placement controls (visible while placing; touch friendly)
local placeBar = Instance.new("Frame")
placeBar.Size = UDim2.new(0, 380, 0, 64)
placeBar.Position = UDim2.new(0.5, -190, 1, -84)
placeBar.BackgroundColor3 = PAPER
placeBar.Visible = false
placeBar.Parent = gui
scalable(placeBar)
corner(placeBar, 12)
local confirmButton = button(placeBar, "Place here", UDim2.new(0, 150, 0, 48), UDim2.new(0, 8, 0, 8), TEAL)
local rotateButton = button(placeBar, "Rotate", UDim2.new(0, 100, 0, 48), UDim2.new(0, 166, 0, 8), TEAL_DARK)
local cancelButton = button(placeBar, "Cancel", UDim2.new(0, 100, 0, 48), UDim2.new(0, 274, 0, 8), CORAL)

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
	end
	return result
end

local refreshPanels
local function refreshHud()
	if not state then
		return
	end
	objectiveLabel.Text = "Objective: " .. state.objective
	local parts = {}
	for _, itemId in { "driftwood", "stone", "fiber", "plank", "rope", "brick", "lantern", "copper", "herb" } do
		table.insert(parts, string.format("%s %d", Config.Items[itemId].name, state.inventory[itemId] or 0))
	end
	resourceLabel.Text = table.concat(parts, "   ")
end

local function stopPlacing()
	placingStructureId = nil
	removeMode = false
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
	local inBounds = math.abs(localX) <= Config.BuildBounds and math.abs(localZ) <= Config.BuildBounds
	ghost.Color = if inBounds then TEAL else CORAL
	confirmButton.Text = if inBounds then "Place here" else "Out of bounds"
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
	end
end)

-- Remove mode: tap a structure you own.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not removeMode then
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
			invoke("RemoveStructure", placementId)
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
	-- Inventory with filters (accessibility: find things fast)
	clearList(inventoryList)
	local filterFrame = row(inventoryList, 48)
	for i, filter in { "all", "resources", "crafted", "keepsakes" } do
		local fb = button(filterFrame, filter, UDim2.new(0, 72, 0, 36), UDim2.new(0, 8 + (i - 1) * 78, 0, 6), if inventoryFilter == filter then TEAL else TEAL_DARK)
		fb.TextSize = 13
		fb.MouseButton1Click:Connect(function()
			inventoryFilter = filter
			refreshPanels()
		end)
	end
	local resourceItems = { driftwood = true, stone = true, fiber = true, copper = true, herb = true }
	local keepsakeItems = { shell = true, fish = true }
	for _, itemId in Config.ItemOrder do
		local show = inventoryFilter == "all"
			or (inventoryFilter == "resources" and resourceItems[itemId])
			or (inventoryFilter == "keepsakes" and keepsakeItems[itemId])
			or (inventoryFilter == "crafted" and not resourceItems[itemId] and not keepsakeItems[itemId])
		if show then
		local def = Config.Items[itemId]
		local frame = row(inventoryList, 56)
		label(frame, def.name, UDim2.new(0, 170, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
		label(frame, def.description, UDim2.new(1, -90, 0, 24), UDim2.new(0, 12, 0, 28), 13, TEAL_DARK)
		label(frame, tostring(state.inventory[itemId] or 0), UDim2.new(0, 60, 1, 0), UDim2.new(1, -72, 0, 0), 22, INK, Enum.TextXAlignment.Right)
		end
	end
	-- Crafting, grouped with category labels
	clearList(craftList)
	for _, recipeId in Config.RecipeOrder do
		local recipe = Config.Recipes[recipeId]
		local frame = row(craftList, 64)
		local category = if recipeId == "lantern" then "Utility" else "Building"
		label(frame, recipe.name .. "  ·  " .. category, UDim2.new(0, 210, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		label(frame, "Needs " .. costText(recipe.cost), UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local affordable = Logic.canAfford(state.inventory, recipe.cost)
		local craftButton = button(frame, "Craft", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), if affordable then TEAL else Color3.fromRGB(150, 150, 144))
		craftButton.MouseButton1Click:Connect(function()
			invoke("Craft", recipeId)
		end)
	end
	-- Lighthouse shortcut inside crafting panel
	local lighthouseFrame = row(craftList, 76)
	local stage = state.lighthouseStage
	if stage < #Config.LighthouseStages then
		local nextStage = Config.LighthouseStages[stage + 1]
		label(lighthouseFrame, "Lighthouse: " .. nextStage.name, UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		label(lighthouseFrame, "Needs " .. costText(nextStage.cost) .. " (at the lighthouse door)", UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	else
		label(lighthouseFrame, "Lighthouse restored", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
		label(lighthouseFrame, "The light guides every wayfarer home.", UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	end
	-- Building
	clearList(buildList)
	for _, structureId in Config.StructureOrder do
		local def = Config.Structures[structureId]
		local frame = row(buildList, 64)
		label(frame, def.name, UDim2.new(0, 180, 0, 28), UDim2.new(0, 12, 0, 2), 17, INK)
		label(frame, costText(def.cost), UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
		local buildButton = button(frame, "Build", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), TEAL)
		buildButton.MouseButton1Click:Connect(function()
			startPlacing(structureId)
		end)
	end
	local removeFrame = row(buildList, 64)
	label(removeFrame, "Remove a structure", UDim2.new(0, 200, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(removeFrame, "Half the materials come back.", UDim2.new(1, -120, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
	local removeButton = button(removeFrame, if removeMode then "Stop" else "Remove", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 10), CORAL)
	removeButton.MouseButton1Click:Connect(function()
		removeMode = not removeMode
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
	for _, entry in state.directory do
		if entry.userId ~= player.UserId then
			local frame = row(visitList, 60)
			label(frame, entry.name, UDim2.new(0, 180, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
			label(
				frame,
				if entry.allowVisits then "Receiving visitors" else "Not receiving visitors",
				UDim2.new(1, -120, 0, 24),
				UDim2.new(0, 12, 0, 30),
				13,
				TEAL_DARK
			)
			local sailButton = button(frame, "Sail", UDim2.new(0, 84, 0, 44), UDim2.new(1, -96, 0, 8), if entry.allowVisits then TEAL else Color3.fromRGB(150, 150, 144))
			sailButton.MouseButton1Click:Connect(function()
				local result = invoke("VisitIsland", entry.userId)
				if result and result.ok then
					visitPanel.Visible = false
				end
			end)
		end
	end
	if #state.directory <= 1 then
		local frame = row(visitList, 56)
		label(frame, "No other wayfarers in this server yet. Invite a friend to test visits.", UDim2.new(1, -24, 1, 0), UDim2.new(0, 12, 0, 0), 14, INK)
	end
	-- Journal and missions: guide first, then milestones and memories
	clearList(journalList)
	local guideFrame = row(journalList, 72)
	label(guideFrame, "Keeper's journal", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(guideFrame, "Gather, craft, restore the lighthouse, then sail to Verdant Reach. No hurry. The island waits.", UDim2.new(1, -24, 0, 38), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
	local collectionFrame = row(journalList, 62)
	label(collectionFrame, "Collections", UDim2.new(1, -24, 0, 28), UDim2.new(0, 12, 0, 2), 16, INK)
	label(collectionFrame, string.format("Shells %d · Fish %d · Discoveries %d / %d", state.inventory.shell or 0, state.inventory.fish or 0, (function() local c = 0 for _ in state.discoveries or {} do c += 1 end return c end)(), #Config.DiscoveryOrder), UDim2.new(1, -24, 0, 24), UDim2.new(0, 12, 0, 32), 13, TEAL_DARK)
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
		local dateText = found and state.discoveryDates and state.discoveryDates[discoveryId]
		label(frame, if found then def.text .. (if dateText then "  (" .. dateText .. ")" else "") else "Keep exploring. The archipelago remembers.", UDim2.new(1, -24, 0, 30), UDim2.new(0, 12, 0, 30), 13, TEAL_DARK)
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

local function applyState(newState)
	if type(newState) ~= "table" then
		return
	end
	state = newState
	loading.Visible = false
	refreshHud()
	refreshPanels()
end

Remotes:WaitForChild("StateUpdated").OnClientEvent:Connect(applyState)
Remotes:WaitForChild("Notify").OnClientEvent:Connect(showToast)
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

local swayParts = {}
local swayTimer = 0
game:GetService("RunService").RenderStepped:Connect(function(delta)
	updateGhost()
	swayTimer += delta
	if swayTimer < 0.5 then
		return
	end
	swayTimer = 0
	if #swayParts == 0 then
		for _, descendant in Workspace:GetDescendants() do
			if descendant.Name == "Banner" or descendant.Name == "Flag" then
				table.insert(swayParts, descendant)
			end
		end
	end
	local t = os.clock()
	for _, part in swayParts do
		if part.Parent then
			part.CFrame = part.CFrame * CFrame.Angles(0, math.sin(t * 2 + part.Position.X) * 0.01, 0)
		end
	end
end)
