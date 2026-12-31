--!nonstrict
-- WAYFARER. server entry point.
-- The server owns inventory, crafting, building, progression and saving.
-- Clients only send requests; every request is type-checked, rate-limited,
-- distance-checked and ownership-checked here.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")

local Shared = ReplicatedStorage:WaitForChild("WayfarerShared")
local Config = require(Shared:WaitForChild("Config"))
local Logic = require(Shared:WaitForChild("Logic"))
local Profile = require(Shared:WaitForChild("Profile"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local Commerce = require(Shared:WaitForChild("Commerce"))
local MarketplaceService = game:GetService("MarketplaceService")

local WorldService = require(script.Parent:WaitForChild("WorldService"))
local DataService = require(script.Parent:WaitForChild("DataService"))

local Remotes = ReplicatedStorage:WaitForChild("WayfarerRemotes")
local function remote(name)
	return Remotes:WaitForChild(name)
end

Lighting.ClockTime = 14.6
Lighting.Brightness = 2.2
Lighting.Ambient = Color3.fromRGB(150, 165, 170)
Lighting.OutdoorAmbient = Color3.fromRGB(170, 185, 190)

local islandsFolder = Instance.new("Folder")
islandsFolder.Name = "WayfarerIslands"
islandsFolder.Parent = Workspace
WorldService.buildOcean(Workspace)

local maxStacks = {}
for itemId, def in Config.Items do
	maxStacks[itemId] = def.maxStack
end

local function sanitize(raw)
	return Profile.sanitize(
		raw,
		Config.ItemOrder,
		maxStacks,
		Config.Structures,
		Config.MaxPlacements,
		Config.BuildBounds,
		#Config.LighthouseStages,
		{ discoveries = Config.Discoveries, missions = Config.Missions, cosmetics = Catalog.Cosmetics }
	)
end

local dataService = DataService.new(
	Config.DataStoreName,
	Config.SessionLockStaleSeconds,
	sanitize,
	function()
		return Profile.default(Config.ItemOrder)
	end
)

-- sessions[player] = { profile, canSave, island, slot, currentOwnerId, lastAction = {} }
local sessions = {}
local usedSlots = {}

local function allocateSlot()
	local slot = 0
	while usedSlots[slot] do
		slot += 1
	end
	usedSlots[slot] = true
	return slot
end

local function characterRoot(player)
	local character = player.Character
	if not character then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart")
end

local function distanceTo(player, position)
	local root = characterRoot(player)
	if not root then
		return math.huge
	end
	return (root.Position - position).Magnitude
end

local function rateLimited(session, action)
	local now = os.clock()
	local last = session.lastAction[action] or 0
	if now - last < Config.RemoteCooldownSeconds then
		return true
	end
	session.lastAction[action] = now
	return false
end

local function directory()
	local list = {}
	for other, session in sessions do
		table.insert(list, {
			userId = other.UserId,
			name = other.DisplayName,
			allowVisits = session.profile.allowVisits,
			lighthouseStage = session.profile.lighthouseStage,
		})
	end
	table.sort(list, function(a, b)
		return a.name < b.name
	end)
	return list
end

local function stateFor(player)
	local session = sessions[player]
	if not session then
		return nil
	end
	local profile = session.profile
	return {
		inventory = profile.inventory,
		lighthouseStage = profile.lighthouseStage,
		objective = Config.Objectives[Logic.nextObjective(profile.lighthouseStage, #Config.LighthouseStages) + 1],
		allowVisits = profile.allowVisits,
		allowHelp = profile.allowHelp,
		placementCount = #profile.placements,
		canSave = session.canSave,
		directory = directory(),
		stats = profile.stats,
		discoveries = profile.discoveries,
		claimedMissions = profile.claimedMissions,
		ownedCosmetics = profile.ownedCosmetics,
		equippedCosmetic = profile.equippedCosmetic,
	}
end

local function pushState(player)
	local state = stateFor(player)
	if state then
		remote("StateUpdated"):FireClient(player, state)
	end
end

local function pushAllStates()
	for player in sessions do
		pushState(player)
	end
end

local function notify(player, message)
	remote("Notify"):FireClient(player, message)
end

local function costText(cost)
	local parts = {}
	for _, itemId in Config.ItemOrder do
		if cost[itemId] then
			table.insert(parts, string.format("%d %s", cost[itemId], Config.Items[itemId].name))
		end
	end
	return table.concat(parts, ", ")
end

-- Gameplay actions -----------------------------------------------------------

local function canInteractWithIsland(actor, island)
	if island.isExpedition then
		local actorSession = sessions[actor]
		return actorSession ~= nil and actorSession.profile.lighthouseStage >= Config.Expedition.unlockStage
	end
	local ownerSession = sessions[island.owner]
	if not ownerSession then
		return false
	end
	if actor == island.owner then
		return true
	end
	return ownerSession.profile.allowHelp
end

local function onGather(player, island, node)
	local session = sessions[player]
	if not session or not node.available then
		return
	end
	if rateLimited(session, "gather") then
		return
	end
	if not canInteractWithIsland(player, island) then
		notify(player, "This island's owner has not enabled guest help.")
		return
	end
	if distanceTo(player, node.position) > Config.GatherDistance then
		return
	end
	local yieldAmount = Config.GatherYield[node.resourceId]
	if not yieldAmount then
		return
	end
	local added = Logic.add(session.profile.inventory, node.resourceId, yieldAmount, Config.Items[node.resourceId].maxStack)
	if added <= 0 then
		notify(player, "Your bag is full of " .. Config.Items[node.resourceId].name .. ".")
		return
	end
	session.profile.stats.gathered += added
	WorldService.setNodeAvailable(node, false)
	task.delay(Config.NodeRespawnSeconds, function()
		if node.model.Parent then
			WorldService.setNodeAvailable(node, true)
		end
	end)
	notify(player, string.format("+%d %s", added, Config.Items[node.resourceId].name))
	pushState(player)
end

local function tryRestore(actor, island)
	local actorSession = sessions[actor]
	local ownerSession = sessions[island.owner]
	if not actorSession or not ownerSession then
		return { ok = false, code = "no_session" }
	end
	if not canInteractWithIsland(actor, island) then
		return { ok = false, code = "not_allowed", message = "The owner has not enabled guest help." }
	end
	if distanceTo(actor, island.lighthousePosition) > 30 then
		return { ok = false, code = "too_far", message = "Go to the lighthouse door to restore it." }
	end
	local stage = ownerSession.profile.lighthouseStage
	local nextStage = Config.LighthouseStages[stage + 1]
	if not nextStage then
		return { ok = false, code = "complete", message = "The lighthouse already shines." }
	end
	if not Logic.canAfford(actorSession.profile.inventory, nextStage.cost) then
		return {
			ok = false,
			code = "missing_materials",
			message = string.format("%s needs: %s.", nextStage.name, costText(nextStage.cost)),
		}
	end
	Logic.spend(actorSession.profile.inventory, nextStage.cost)
	ownerSession.profile.lighthouseStage = stage + 1
	actorSession.profile.stats.restored += 1
	WorldService.applyLighthouseStage(island, ownerSession.profile.lighthouseStage)
	if ownerSession.profile.lighthouseStage >= #Config.LighthouseStages then
		notify(island.owner, "The lighthouse shines again. The way is open.")
		if actor ~= island.owner then
			notify(actor, "You helped restore the lighthouse. It shines again.")
		end
	else
		notify(actor, "Lighthouse progress: " .. nextStage.name .. " done.")
	end
	pushState(actor)
	if actor ~= island.owner then
		pushState(island.owner)
	end
	pushAllStates()
	return { ok = true, code = "ok" }
end

local function onRestore(player, island)
	local session = sessions[player]
	if session and not rateLimited(session, "restore") then
		local result = tryRestore(player, island)
		if not result.ok and result.message then
			notify(player, result.message)
		end
	end
end

local function onDock(player, _island)
	remote("OpenVisits"):FireClient(player)
end

local function onDiscover(player, island, discoveryId)
	local session = sessions[player]
	if not session or rateLimited(session, "discover") then
		return
	end
	local def = Config.Discoveries[discoveryId]
	if not def then
		return
	end
	if session.profile.discoveries[discoveryId] then
		notify(player, def.title .. " — " .. def.text)
		return
	end
	session.profile.discoveries[discoveryId] = true
	for itemId, amount in def.reward do
		Logic.add(session.profile.inventory, itemId, amount, Config.Items[itemId].maxStack)
	end
	notify(player, "Journal: " .. def.title .. " — " .. def.text)
	pushState(player)
end

local expeditionIsland = nil
local function onExpeditionReturn(player)
	local session = sessions[player]
	local root = characterRoot(player)
	if session and root then
		root.CFrame = session.island.dockCFrame
		session.currentOwnerId = player.UserId
	end
end

-- Remote handlers ------------------------------------------------------------

remote("RequestState").OnServerInvoke = function(player)
	return stateFor(player)
end

remote("Craft").OnServerInvoke = function(player, recipeId)
	local session = sessions[player]
	if not session or rateLimited(session, "craft") then
		return { ok = false, code = "rate_limited" }
	end
	if type(recipeId) ~= "string" then
		return { ok = false, code = "invalid_recipe" }
	end
	local recipe = Config.Recipes[recipeId]
	if not recipe then
		return { ok = false, code = "unknown_recipe" }
	end
	local inventory = session.profile.inventory
	if (inventory[recipe.output] or 0) + recipe.outputAmount > Config.Items[recipe.output].maxStack then
		return { ok = false, code = "bag_full", message = "No room for more " .. recipe.name .. "." }
	end
	if not Logic.spend(inventory, recipe.cost) then
		return {
			ok = false,
			code = "missing_materials",
			message = string.format("%s needs: %s.", recipe.name, costText(recipe.cost)),
		}
	end
	Logic.add(inventory, recipe.output, recipe.outputAmount, Config.Items[recipe.output].maxStack)
	session.profile.stats.crafted += 1
	pushState(player)
	return { ok = true, code = "ok", message = "Crafted " .. recipe.name .. "." }
end

remote("PlaceStructure").OnServerInvoke = function(player, structureId, x, z, rotation)
	local session = sessions[player]
	if not session or rateLimited(session, "place") then
		return { ok = false, code = "rate_limited" }
	end
	-- x/z are island-local coordinates; the server re-derives the world
	-- position from the player's own island, so clients cannot place on
	-- someone else's island by sending foreign coordinates.
	local check = Logic.checkPlacement(
		Config.Structures,
		session.profile.placements,
		structureId,
		x,
		z,
		rotation,
		Config.BuildBounds,
		Config.GridSize,
		Config.MaxPlacements
	)
	if not check.ok then
		return { ok = false, code = check.code, message = "Cannot build there (" .. check.code .. ")." }
	end
	local snappedX = Logic.snap(x, Config.GridSize)
	local snappedZ = Logic.snap(z, Config.GridSize)
	local worldPos = session.island.origin + Vector3.new(snappedX, 0, snappedZ)
	if distanceTo(player, worldPos) > Config.BuildDistance then
		return { ok = false, code = "too_far", message = "Move closer to build there." }
	end
	local def = Config.Structures[structureId]
	if not Logic.spend(session.profile.inventory, def.cost) then
		return {
			ok = false,
			code = "missing_materials",
			message = string.format("%s needs: %s.", def.name, costText(def.cost)),
		}
	end
	local placement = {
		id = HttpService:GenerateGUID(false),
		structureId = structureId,
		x = snappedX,
		z = snappedZ,
		rotation = rotation,
	}
	table.insert(session.profile.placements, placement)
	WorldService.addPlacement(session.island, placement)
	session.profile.stats.built += 1
	pushState(player)
	return { ok = true, code = "ok", message = "Built " .. def.name .. "." }
end

remote("RemoveStructure").OnServerInvoke = function(player, placementId)
	local session = sessions[player]
	if not session or rateLimited(session, "remove") then
		return { ok = false, code = "rate_limited" }
	end
	if type(placementId) ~= "string" or #placementId > 64 then
		return { ok = false, code = "invalid_id" }
	end
	for index, placement in session.profile.placements do
		if placement.id == placementId then
			local worldPos = session.island.origin + Vector3.new(placement.x, 0, placement.z)
			if distanceTo(player, worldPos) > Config.BuildDistance then
				return { ok = false, code = "too_far", message = "Move closer to remove that." }
			end
			table.remove(session.profile.placements, index)
			WorldService.removePlacement(session.island, placementId)
			local refund = Logic.refundFor(Config.Structures[placement.structureId].cost)
			for itemId, amount in refund do
				Logic.add(session.profile.inventory, itemId, amount, Config.Items[itemId].maxStack)
			end
			pushState(player)
			return { ok = true, code = "ok", message = "Removed. Half the materials were recovered." }
		end
	end
	return { ok = false, code = "not_found" }
end

remote("RestoreLighthouse").OnServerInvoke = function(player)
	local session = sessions[player]
	if not session or rateLimited(session, "restore") then
		return { ok = false, code = "rate_limited" }
	end
	return tryRestore(player, session.island)
end

remote("SetPermissions").OnServerInvoke = function(player, allowVisits, allowHelp)
	local session = sessions[player]
	if not session or rateLimited(session, "permissions") then
		return { ok = false, code = "rate_limited" }
	end
	if type(allowVisits) ~= "boolean" or type(allowHelp) ~= "boolean" then
		return { ok = false, code = "invalid_permissions" }
	end
	session.profile.allowVisits = allowVisits
	session.profile.allowHelp = allowHelp
	pushAllStates()
	return { ok = true, code = "ok" }
end

remote("VisitIsland").OnServerInvoke = function(player, targetUserId)
	local session = sessions[player]
	if not session or rateLimited(session, "visit") then
		return { ok = false, code = "rate_limited" }
	end
	if type(targetUserId) ~= "number" or targetUserId ~= math.floor(targetUserId) then
		return { ok = false, code = "invalid_target" }
	end
	local target = Players:GetPlayerByUserId(targetUserId)
	local targetSession = target and sessions[target]
	if not target or not targetSession then
		return { ok = false, code = "not_in_server", message = "That wayfarer is not in this server." }
	end
	if target ~= player and not targetSession.profile.allowVisits then
		return { ok = false, code = "visits_closed", message = target.DisplayName .. " is not receiving visitors." }
	end
	local root = characterRoot(player)
	if not root then
		return { ok = false, code = "no_character" }
	end
	root.CFrame = targetSession.island.dockCFrame
	session.currentOwnerId = target.UserId
	return {
		ok = true,
		code = "ok",
		message = if target == player then "Welcome home." else "You sailed to " .. target.DisplayName .. "'s island.",
	}
end

remote("SailExpedition").OnServerInvoke = function(player)
	local session = sessions[player]
	if not session or rateLimited(session, "expedition") then
		return { ok = false, code = "rate_limited" }
	end
	if session.profile.lighthouseStage < Config.Expedition.unlockStage then
		return {
			ok = false,
			code = "locked",
			message = "Restore the lighthouse base first. Then the Reach route opens.",
		}
	end
	local root = characterRoot(player)
	if not root or not expeditionIsland then
		return { ok = false, code = "no_character" }
	end
	root.CFrame = expeditionIsland.dockCFrame
	session.currentOwnerId = 0
	return { ok = true, code = "ok", message = "You sailed to Verdant Reach. Copper and herbs grow here." }
end

local function missionProgress(session, mission)
	if mission.kind == "discoveries" then
		local count = 0
		for _ in session.profile.discoveries do
			count += 1
		end
		return count
	elseif mission.kind == "lighthouseStage" then
		return session.profile.lighthouseStage
	else
		return session.profile.stats[mission.kind] or 0
	end
end

remote("ClaimMission").OnServerInvoke = function(player, missionId)
	local session = sessions[player]
	if not session or rateLimited(session, "mission") then
		return { ok = false, code = "rate_limited" }
	end
	if type(missionId) ~= "string" or not Config.Missions[missionId] then
		return { ok = false, code = "unknown_mission" }
	end
	if session.profile.claimedMissions[missionId] then
		return { ok = false, code = "already_claimed" }
	end
	local mission = Config.Missions[missionId]
	if missionProgress(session, mission) < mission.target then
		return { ok = false, code = "incomplete", message = "Mission not complete yet: " .. mission.title }
	end
	session.profile.claimedMissions[missionId] = true
	for itemId, amount in mission.reward do
		Logic.add(session.profile.inventory, itemId, amount, Config.Items[itemId].maxStack)
	end
	if mission.grantsCosmetic then
		session.profile.ownedCosmetics[mission.grantsCosmetic] = true
	end
	pushState(player)
	return { ok = true, code = "ok", message = "Mission complete: " .. mission.title }
end

remote("EquipCosmetic").OnServerInvoke = function(player, cosmeticId)
	local session = sessions[player]
	if not session or rateLimited(session, "cosmetic") then
		return { ok = false, code = "rate_limited" }
	end
	if cosmeticId == nil then
		session.profile.equippedCosmetic = nil
		pushState(player)
		return { ok = true, code = "ok" }
	end
	if type(cosmeticId) ~= "string" or not Catalog.Cosmetics[cosmeticId] then
		return { ok = false, code = "unknown_cosmetic" }
	end
	if not session.profile.ownedCosmetics[cosmeticId] then
		return { ok = false, code = "not_owned", message = "You do not own that yet." }
	end
	session.profile.equippedCosmetic = cosmeticId
	pushState(player)
	return { ok = true, code = "ok", message = "Equipped " .. Catalog.Cosmetics[cosmeticId].name .. "." }
end

-- Commerce: developer product receipts. The allowlist is empty until real
-- products are created in Creator Dashboard and approved by the owner, so
-- every receipt currently returns NotProcessedYet and grants nothing.
MarketplaceService.ProcessReceipt = function(receiptInfo)
	local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
	local session = player and sessions[player]
	if not session then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local decision = Commerce.decide(
		session.profile,
		receiptInfo,
		player.UserId,
		Catalog.ProductAllowlist,
		Catalog.Cosmetics
	)
	if decision.action == "already_processed" then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	if decision.action ~= "grant" then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	Commerce.applyGrant(session.profile, receiptInfo, decision.cosmeticId)
	if session.canSave and not dataService:save(player, session, false) then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	pushState(player)
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

-- Player lifecycle -----------------------------------------------------------

local callbacks = {
	onGather = onGather,
	onRestore = onRestore,
	onDock = onDock,
	onDiscover = onDiscover,
	onExpeditionReturn = onExpeditionReturn,
}

expeditionIsland = WorldService.buildExpedition(
	islandsFolder,
	Vector3.new(Config.Expedition.origin.x, Config.Expedition.origin.y, Config.Expedition.origin.z),
	callbacks
)

local function onPlayerAdded(player)
	local loaded = dataService:load(player)
	local slot = allocateSlot()
	local origin = Vector3.new(slot * Config.IslandSpacing, 0, 0)
	local island = WorldService.buildIsland(islandsFolder, player, origin, callbacks)
	local session = {
		profile = loaded.profile,
		canSave = loaded.canSave,
		island = island,
		slot = slot,
		currentOwnerId = player.UserId,
		lastAction = {},
	}
	sessions[player] = session

	WorldService.applyLighthouseStage(island, session.profile.lighthouseStage)
	for _, placement in session.profile.placements do
		WorldService.addPlacement(island, placement)
	end

	local function teleportHome()
		local root = characterRoot(player)
		if root then
			root.CFrame = island.spawnCFrame
			session.currentOwnerId = player.UserId
		end
	end
	player.CharacterAdded:Connect(function()
		task.wait(0.2)
		teleportHome()
	end)
	if player.Character then
		teleportHome()
	end

	if not session.canSave then
		task.delay(2, function()
			if sessions[player] == session then
				notify(player, "Saving is unavailable in this session, so progress will not be kept. Your saved island is untouched.")
			end
		end)
	end
	pushAllStates()
end

local function onPlayerRemoving(player)
	local session = sessions[player]
	if not session then
		return
	end
	sessions[player] = nil
	usedSlots[session.slot] = nil
	dataService:save(player, session, true)
	if session.island.model then
		session.island.model:Destroy()
	end
	pushAllStates()
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

-- Autosave + lock heartbeat + water rescue.
task.spawn(function()
	while true do
		task.wait(Config.AutosaveSeconds)
		for player, session in sessions do
			task.spawn(function()
				dataService:save(player, session, false)
			end)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(2)
		for player, session in sessions do
			local root = characterRoot(player)
			if root and root.Position.Y < -8 then
				local owner = Players:GetPlayerByUserId(session.currentOwnerId)
				local ownerSession = owner and sessions[owner]
				root.CFrame = if ownerSession then ownerSession.island.dockCFrame else session.island.spawnCFrame
			end
		end
	end
end)

game:BindToClose(function()
	for player, session in sessions do
		dataService:save(player, session, true)
	end
end)
