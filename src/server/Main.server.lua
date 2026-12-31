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
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("WayfarerShared")
local Config = require(Shared:WaitForChild("Config"))
local Logic = require(Shared:WaitForChild("Logic"))
local Profile = require(Shared:WaitForChild("Profile"))
local Catalog = require(Shared:WaitForChild("Catalog"))
local Commerce = require(Shared:WaitForChild("Commerce"))
local MarketplaceService = game:GetService("MarketplaceService")

local WorldService = require(script.Parent:WaitForChild("WorldService"))
local DataService = require(script.Parent:WaitForChild("DataService"))
local Analytics = require(script.Parent:WaitForChild("Analytics"))

local Remotes = ReplicatedStorage:WaitForChild("WayfarerRemotes")
local function remote(name)
	return Remotes:WaitForChild(name)
end

-- Safe waiting platform: characters spawn here, never in the void,
-- while their island loads. Teleported home as soon as it is ready.
local waiting = Instance.new("Part")
waiting.Name = "WaitingPlatform"
waiting.Size = Vector3.new(40, 2, 40)
waiting.Position = Vector3.new(0, 8, 300)
waiting.Anchored = true
waiting.Color = Color3.fromRGB(244, 231, 205)
waiting.Material = Enum.Material.Sand
waiting.Parent = Workspace
local spawnLocation = Instance.new("SpawnLocation")
spawnLocation.Name = "WayfarerSpawn"
spawnLocation.Size = Vector3.new(10, 1, 10)
spawnLocation.Position = Vector3.new(0, 9.6, 300)
spawnLocation.Anchored = true
spawnLocation.Neutral = true
spawnLocation.Transparency = 0.4
spawnLocation.Color = Color3.fromRGB(38, 166, 154)
spawnLocation.Parent = Workspace

-- Golden-hour art direction: warm sun, soft sea fog, gentle bloom.
Lighting.ClockTime = 16.7
Lighting.Brightness = 2.4
Lighting.Ambient = Color3.fromRGB(165, 170, 165)
Lighting.OutdoorAmbient = Color3.fromRGB(185, 195, 195)
Lighting.FogColor = Color3.fromRGB(190, 220, 222)
Lighting.FogStart = 400
Lighting.FogEnd = 2400
Lighting.GlobalShadows = true
local atmosphere = Instance.new("Atmosphere")
atmosphere.Density = 0.28
atmosphere.Offset = 0.4
atmosphere.Color = Color3.fromRGB(214, 236, 238)
atmosphere.Decay = Color3.fromRGB(120, 170, 180)
atmosphere.Parent = Lighting
local bloom = Instance.new("BloomEffect")
bloom.Intensity = 0.35
bloom.Size = 24
bloom.Threshold = 0.85
bloom.Parent = Lighting
task.spawn(function()
	-- Slow golden day cycle: atmosphere lives without punishing anyone.
	while true do
		task.wait(20)
		Lighting.ClockTime = 16.7 + math.sin(os.clock() / 240) * 1.1
	end
end)
local grade = Instance.new("ColorCorrectionEffect")
grade.Saturation = 0.12
grade.Contrast = 0.05
grade.TintColor = Color3.fromRGB(255, 244, 230)
grade.Parent = Lighting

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
local notify, pushState -- forward declarations
local sessions = {}
local pending = {} -- player -> true while loading (leaving-during-load guard)
local usedSlots = {}

local function allocateSlot()
	for slot = 0, Config.MaxPlayers - 1 do
		if not usedSlots[slot] then
			usedSlots[slot] = true
			return slot
		end
	end
	return nil -- server full: capacity is a hard design limit
end

-- Serialized save: autosave, leaving, shutdown and receipts never race.
local function saveSession(player, session, releaseLock)
	while session.saving do
		task.wait(0.1)
	end
	session.saving = true
	local ok, reason = dataService:save(player, session, releaseLock)
	session.saving = false
	if not ok then
		Analytics.saveFailed(player)
		if reason == "lock_lost" and session.canSave then
			session.canSave = false
			if sessions[player] == session then
				notify(player, "Your saved island was opened in another session. Progress here will not be kept.")
				pushState(player)
			end
		end
	end
	return ok, reason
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
		discoveryDates = profile.discoveryDates,
		claimedMissions = profile.claimedMissions,
		ownedCosmetics = profile.ownedCosmetics,
		equippedCosmetic = profile.equippedCosmetic,
	}
end

pushState = function(player)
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

notify = function(player, message)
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
		notify(player, if island.isExpedition
			then "Restore the lighthouse base first. Then the Reach route opens."
			else "This island's owner has not enabled guest help.")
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
	Analytics.lighthouseStage(actor, ownerSession.profile.lighthouseStage)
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

local function onDock(player, island)
	if sessions[player] and island.dockPosition and distanceTo(player, island.dockPosition) <= 24 then
		remote("OpenVisits"):FireClient(player)
	end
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
	local stonePosition = island.discoveryPositions and island.discoveryPositions[discoveryId]
	if not stonePosition or distanceTo(player, stonePosition) > 20 then
		return
	end
	if island.isExpedition then
		if session.profile.lighthouseStage < Config.Expedition.unlockStage then
			return
		end
	elseif island.owner ~= player then
		notify(player, "Discoveries on another wayfarer's island are theirs to find.")
		return
	end
	if session.profile.discoveries[discoveryId] then
		notify(player, def.title .. " — " .. def.text)
		return
	end
	if not Logic.canAddAll(session.profile.inventory, def.reward, maxStacks) then
		notify(player, "Your bag is too full for what you found here. Make room and look again.")
		return
	end
	session.profile.discoveries[discoveryId] = true
	session.profile.discoveryDates = session.profile.discoveryDates or {}
	session.profile.discoveryDates[discoveryId] = os.date("%Y-%m-%d")
	Analytics.discovery(player)
	for itemId, amount in def.reward do
		Logic.add(session.profile.inventory, itemId, amount, Config.Items[itemId].maxStack)
	end
	notify(player, "Discovery: " .. def.title .. " — " .. def.text)
	pushState(player)
end

local function onFish(player, island)
	local session = sessions[player]
	if not session or rateLimited(session, "fish") then
		return
	end
	if not island.dockPosition or distanceTo(player, island.dockPosition) > 30 then
		return
	end
	if session.fishing then
		notify(player, "Wait for a bite...")
		return
	end
	session.fishing = true
	notify(player, "You cast your line into the golden water...")
	task.delay(2.5 + math.random() * 2, function()
		session.fishing = false
		if sessions[player] ~= session then
			return
		end
		if math.random() < 0.72 then
			local roll = math.random()
			local rarity = if roll > 0.97 then "Golden fish (rare)" elseif roll > 0.85 then "Silver fish (uncommon)" else "Fish (common)"
			local amount = if roll > 0.97 then 3 elseif roll > 0.85 then 2 else 1
			local added = Logic.add(session.profile.inventory, "fish", amount, Config.Items.fish.maxStack)
			if added > 0 then
				session.profile.stats.gathered += added
				notify(player, string.format("+%d %s. A fine catch, wayfarer.", added, rarity))
				pushState(player)
			else
				notify(player, "Your bag is full of fish.")
			end
		else
			notify(player, "It slipped away. The sea keeps its secrets today.")
		end
	end)
end

local GUESTBOOK_WORDS = {
	"Beautiful island, wayfarer.",
	"The lighthouse looks loved.",
	"Thank you for the visit.",
	"Your garden made me smile.",
}
local function onGuestbook(player, island)
	local session = sessions[player]
	if not session or rateLimited(session, "guestbook") then
		return
	end
	if island.dockPosition and distanceTo(player, island.dockPosition) > 30 then
		return
	end
	local word = GUESTBOOK_WORDS[math.random(#GUESTBOOK_WORDS)]
	if island.owner and island.owner ~= player then
		notify(island.owner, player.DisplayName .. " signed your guestbook: " .. word)
		notify(player, "You signed the guestbook: " .. word)
	else
		notify(player, "Your guestbook waits for visitors: " .. word)
	end
end

local expeditionIsland = nil
local function onExpeditionReturn(player)
	local session = sessions[player]
	local root = characterRoot(player)
	if session and root and expeditionIsland and expeditionIsland.dockPosition
		and distanceTo(player, expeditionIsland.dockPosition) <= 24 then
		root.CFrame = session.island.dockCFrame
		session.currentOwnerId = player.UserId
	end
end

-- Remote handlers ------------------------------------------------------------

remote("RequestState").OnServerInvoke = function(player)
	local session = sessions[player]
	if session and rateLimited(session, "requestState") then
		return nil
	end
	return stateFor(player)
end

remote("Craft").OnServerInvoke = function(player, recipeId)
	local session = sessions[player]
	if not session or rateLimited(session, "craft") then
		return { ok = false, code = "rate_limited" }
	end
	if type(recipeId) ~= "string" or #recipeId > 64 then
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
	task.delay(1, function()
		if sessions[player] == session then
			notify(player, "Optional: find the ruins, gather copper, or just sit by the shore.")
		end
	end)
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
	if type(missionId) ~= "string" or #missionId > 64 or not Config.Missions[missionId] then
		return { ok = false, code = "unknown_mission" }
	end
	if session.profile.claimedMissions[missionId] then
		return { ok = false, code = "already_claimed" }
	end
	local mission = Config.Missions[missionId]
	if missionProgress(session, mission) < mission.target then
		return { ok = false, code = "incomplete", message = "Mission not complete yet: " .. mission.title }
	end
	if not Logic.canAddAll(session.profile.inventory, mission.reward, maxStacks) then
		return { ok = false, code = "bag_full", message = "Make room in your bag, then claim: " .. mission.title }
	end
	session.profile.claimedMissions[missionId] = true
	Analytics.missionClaim(player)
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
		WorldService.applyCosmetic(session.island, nil)
		pushState(player)
		return { ok = true, code = "ok" }
	end
	if type(cosmeticId) ~= "string" or #cosmeticId > 64 or not Catalog.Cosmetics[cosmeticId] then
		return { ok = false, code = "unknown_cosmetic" }
	end
	if not session.profile.ownedCosmetics[cosmeticId] then
		return { ok = false, code = "not_owned", message = "You do not own that yet." }
	end
	session.profile.equippedCosmetic = cosmeticId
	WorldService.applyCosmetic(session.island, cosmeticId)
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
	if not session.canSave then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ownedBefore = session.profile.ownedCosmetics[decision.cosmeticId] == true
	Commerce.applyGrant(session.profile, receiptInfo, decision.cosmeticId)
	if not saveSession(player, session, false) then
		-- Roll back so a Roblox retry re-decides instead of seeing a
		-- processed receipt that was never persisted.
		if not ownedBefore then
			session.profile.ownedCosmetics[decision.cosmeticId] = nil
		end
		for index = #session.profile.processedReceipts, 1, -1 do
			if session.profile.processedReceipts[index] == receiptInfo.PurchaseId then
				table.remove(session.profile.processedReceipts, index)
			end
		end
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
	onFish = onFish,
	onGuestbook = onGuestbook,
}

expeditionIsland = WorldService.buildExpedition(
	islandsFolder,
	Vector3.new(Config.Expedition.origin.x, Config.Expedition.origin.y, Config.Expedition.origin.z),
	callbacks
)

local function onPlayerAdded(player)
	if pending[player] or sessions[player] then
		return
	end
	pending[player] = true
	-- Studio playtests start instantly on a temporary profile; real
	-- servers always load from DataStore.
	local loaded = if RunService:IsStudio()
		then { profile = Profile.default(Config.ItemOrder), canSave = false, reason = "studio", lockToken = nil }
		else dataService:load(player)
	pending[player] = nil
	if not player:IsDescendantOf(Players) then
		-- Left during load: release the lock, build nothing, leak nothing.
		if loaded.canSave then
			dataService:save(player, { profile = loaded.profile, canSave = true, lockToken = loaded.lockToken }, true)
		end
		return
	end
	local slot = allocateSlot()
	if slot == nil then
		if loaded.canSave then
			dataService:save(player, { profile = loaded.profile, canSave = true, lockToken = loaded.lockToken }, true)
		end
		player:Kick("This archipelago is full (" .. Config.MaxPlayers .. " wayfarers). Try another server.")
		return
	end
	-- Loaded placements must pass the same rules as new construction.
	local accepted = {}
	for _, placement in loaded.profile.placements do
		local check = Logic.checkPlacement(
			Config.Structures, accepted, placement.structureId,
			placement.x, placement.z, placement.rotation,
			Config.BuildBounds, Config.GridSize, Config.MaxPlacements
		)
		if check.ok then
			table.insert(accepted, placement)
		else
			warn("[WAYFARER] Dropped invalid loaded placement", placement.id, check.code)
		end
	end
	loaded.profile.placements = accepted

	local origin = Vector3.new(slot * Config.IslandSpacing, 0, 0)
	local island = WorldService.buildIsland(islandsFolder, player, origin, callbacks)
	local session = {
		profile = loaded.profile,
		canSave = loaded.canSave,
		lockToken = loaded.lockToken,
		island = island,
		slot = slot,
		currentOwnerId = player.UserId,
		lastAction = {},
		connections = {},
	}
	sessions[player] = session

	WorldService.applyLighthouseStage(island, session.profile.lighthouseStage)
	WorldService.applyCosmetic(island, session.profile.equippedCosmetic)
	for _, placement in session.profile.placements do
		WorldService.addPlacement(island, placement)
	end
	Analytics.sessionStart(player, session.canSave)
	-- First-minute hook: starter kit and a clear first goal, no tutorial wall.
	local stats = session.profile.stats
	if session.profile.lighthouseStage == 0 and stats.gathered == 0 and stats.crafted == 0 and stats.built == 0 then
		local empty = true
		for _, amount in session.profile.inventory do
			if amount > 0 then
				empty = false
			end
		end
		if empty then
			session.profile.inventory.driftwood = 4
			session.profile.inventory.stone = 2
			session.profile.inventory.fiber = 2
			task.delay(1.5, function()
				if sessions[player] == session then
					notify(player, "Welcome to your island, wayfarer. Gather, craft planks, and restore the lighthouse.")
				end
			end)
		end
	end

	local function teleportHome()
		for _ = 1, 100 do
			if sessions[player] ~= session then
				return
			end
			local root = characterRoot(player)
			if root then
				root.Anchored = false
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = island.spawnCFrame
				session.currentOwnerId = player.UserId
				-- Confirm arrival; retry if physics snapped us back.
				task.wait(0.3)
				if root.Parent and (root.Position - island.spawnCFrame.Position).Magnitude > 30 then
					root.CFrame = island.spawnCFrame
				end
				return
			end
			task.wait(0.2)
		end
	end
	table.insert(session.connections, player.CharacterAdded:Connect(function()
		task.spawn(teleportHome)
	end))
	if player.Character then
		task.spawn(teleportHome)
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
		return -- still loading; onPlayerAdded releases the lock itself
	end
	sessions[player] = nil
	for _, connection in session.connections do
		connection:Disconnect()
	end
	-- Send visitors home before the island disappears under them.
	for other, otherSession in sessions do
		if otherSession.currentOwnerId == player.UserId then
			local root = characterRoot(other)
			if root then
				root.CFrame = otherSession.island.spawnCFrame
			end
			otherSession.currentOwnerId = other.UserId
			notify(other, player.DisplayName .. " sailed away, so you returned home.")
		end
	end
	if session.island.model then
		session.island.model:Destroy()
	end
	usedSlots[session.slot] = nil -- freed only after the island is gone
	saveSession(player, session, true)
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
		local stagger = 0
		for player, session in sessions do
			stagger += 1
			local delaySeconds = stagger * 2
			task.spawn(function()
				task.wait(delaySeconds)
				if sessions[player] == session then
					saveSession(player, session, false)
				end
			end)
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(2)
		for player, session in sessions do
			local root = characterRoot(player)
			if root and root.Position.Z > 200 and root.Position.Y > 0 then
				-- Still on the waiting platform: island is ready, go home.
				root.CFrame = session.island.spawnCFrame
				session.currentOwnerId = player.UserId
			elseif root and root.Position.Y < -8 then
				local owner = Players:GetPlayerByUserId(session.currentOwnerId)
				local ownerSession = owner and sessions[owner]
				root.CFrame = if ownerSession then ownerSession.island.dockCFrame else session.island.spawnCFrame
			end
		end
	end
end)

game:BindToClose(function()
	local remaining = 0
	for player, session in sessions do
		remaining += 1
		task.spawn(function()
			saveSession(player, session, true)
			remaining -= 1
		end)
	end
	local deadline = os.clock() + 25
	while remaining > 0 and os.clock() < deadline do
		task.wait(0.2)
	end
end)
