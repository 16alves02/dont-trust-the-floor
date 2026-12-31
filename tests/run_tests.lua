--!strict
-- Unit tests for the pure modules (Config, Logic, Profile).
-- Run with Lune from the repository root:  lune run tests/run_tests.lua
-- These cover the server rules that must never trust the client:
-- inventory, crafting costs, placement validation, profile sanitising
-- and migration. Roblox-only behaviour is covered by docs/TESTING.md.

local Config = require("../src/shared/Config")
local Logic = require("../src/shared/Logic")
local Profile = require("../src/shared/Profile")
local Catalog = require("../src/shared/Catalog")
local Commerce = require("../src/shared/Commerce")

local passed = 0
local failed = 0

local function check(name: string, condition: boolean)
	if condition then
		passed += 1
		print("PASS " .. name)
	else
		failed += 1
		print("FAIL " .. name)
	end
end

local function eq(name: string, actual: any, expected: any)
	check(string.format("%s (expected %s, got %s)", name, tostring(expected), tostring(actual)), actual == expected)
end

-- Inventory / crafting -------------------------------------------------------
local inv = { driftwood = 5, stone = 0 }
check("canAfford true when covered", Logic.canAfford(inv, { driftwood = 2 }))
check("canAfford false when short", not Logic.canAfford(inv, { driftwood = 6 }))
check("canAfford false for missing item", not Logic.canAfford(inv, { fiber = 1 }))
check("spend succeeds when affordable", Logic.spend(inv, { driftwood = 2 }))
eq("spend deducts", inv.driftwood, 3)
check("spend fails when short", not Logic.spend(inv, { driftwood = 99 }))
eq("failed spend does not mutate", inv.driftwood, 3)
eq("add returns added amount", Logic.add(inv, "stone", 4, 999), 4)
eq("add clamps to max stack", Logic.add(inv, "stone", 5000, 999), 995)
eq("add rejects negative", Logic.add(inv, "stone", -3, 999), 0)
eq("add rejects NaN amount", Logic.add(inv, "stone", 0 / 0, 999), 0)

-- Crafting recipes are consistent with items and costs.
for recipeId, recipe in Config.Recipes do
	check("recipe " .. recipeId .. " output exists", Config.Items[recipe.output] ~= nil)
	for itemId, amount in recipe.cost do
		check("recipe " .. recipeId .. " cost " .. itemId .. " exists", Config.Items[itemId] ~= nil and amount > 0)
	end
end
-- A full crafting chain is affordable from gathered resources.
local chain = { driftwood = 4, fiber = 4, stone = 4 }
check("craft plank x2", Logic.spend(chain, Config.Recipes.plank.cost) and Logic.spend(chain, Config.Recipes.plank.cost))
check("craft rope", Logic.spend(chain, Config.Recipes.rope.cost))
check("craft brick", Logic.spend(chain, Config.Recipes.brick.cost))

-- Lighthouse stages reference real items and are sequentially affordable
-- in principle (costs only use gatherable or craftable items).
for index, stage in Config.LighthouseStages do
	for itemId in stage.cost do
		check("lighthouse stage " .. index .. " item " .. itemId, Config.Items[itemId] ~= nil)
	end
end
eq("objective count matches stages + complete", #Config.Objectives, #Config.LighthouseStages + 1)

-- Placement ------------------------------------------------------------------
local placements = {
	{ id = "a", structureId = "workbench", x = 0, z = 0, rotation = 0 },
}
local function placement(structureId, x, z, rotation, existing)
	return Logic.checkPlacement(
		Config.Structures,
		existing or placements,
		structureId,
		x,
		z,
		rotation,
		Config.BuildBounds,
		Config.GridSize,
		Config.MaxPlacements
	)
end
check("valid placement", placement("chest", 16, 8, 90).ok)
eq("unknown structure rejected", placement("castle", 16, 8, 0).code, "unknown_structure")
eq("non-number position rejected", placement("chest", "16", 8, 0).code, "invalid_position")
eq("NaN position rejected", placement("chest", 0 / 0, 8, 0).code, "invalid_position")
eq("bad rotation rejected", placement("chest", 16, 8, 45).code, "invalid_rotation")
eq("out of bounds rejected", placement("chest", 200, 0, 0).code, "out_of_bounds")
eq("lighthouse area reserved", placement("chest", 0, -40, 0).code, "reserved_area")
eq("spawn area reserved", placement("chest", 0, 36, 0).code, "reserved_area")
eq("overlap rejected", placement("chest", 4, 0, 0).code, "overlap")
local many = {}
for i = 1, Config.MaxPlacements do
	table.insert(many, { id = tostring(i), structureId = "pathStone", x = -40 + (i % 10) * 8, z = -40 + math.floor(i / 10) * 8, rotation = 0 })
end
eq("placement limit enforced", placement("pathStone", 40, 40, 0, many).code, "placement_limit")
eq("snap rounds to grid", Logic.snap(13, 4), 12)
eq("refund is half, rounded down", Logic.refundFor({ plank = 5 }).plank, 2)

-- Profile sanitising / migration ---------------------------------------------
local maxStacks = {}
for itemId, def in Config.Items do
	maxStacks[itemId] = def.maxStack
end
local function sanitize(raw)
	return Profile.sanitize(raw, Config.ItemOrder, maxStacks, Config.Structures, Config.MaxPlacements, Config.BuildBounds, #Config.LighthouseStages, {
		discoveries = Config.Discoveries,
		missions = Config.Missions,
		cosmetics = Catalog.Cosmetics,
	})
end

local fresh = sanitize(nil)
eq("nil profile becomes default", fresh.lighthouseStage, 0)
eq("default inventory zeroed", fresh.inventory.driftwood, 0)
check("default visits allowed", fresh.allowVisits)
check("default guest help off", not fresh.allowHelp)

local hostile = sanitize({
	version = 99,
	inventory = { driftwood = 100000, stone = -50, fiber = "lots", gold = 500 },
	lighthouseStage = 42,
	allowVisits = "yes",
	allowHelp = true,
	placements = {
		{ id = "ok-1", structureId = "chest", x = 8, z = 8, rotation = 90 },
		{ id = "ok-1", structureId = "chest", x = 16, z = 8, rotation = 0 }, -- duplicate id
		{ id = "bad-1", structureId = "castle", x = 0, z = 0, rotation = 0 }, -- unknown structure
		{ id = "bad-2", structureId = "chest", x = 9999, z = 0, rotation = 0 }, -- out of bounds
		{ id = "bad-3", structureId = "chest", x = 0 / 0, z = 0, rotation = 0 }, -- NaN
		"not a table",
	},
	stats = { gathered = -1, crafted = 12.9 },
})
eq("inventory clamped to max stack", hostile.inventory.driftwood, 999)
eq("negative inventory clamped to zero", hostile.inventory.stone, 0)
eq("non-number inventory zeroed", hostile.inventory.fiber, 0)
check("unknown items dropped", hostile.inventory.gold == nil)
eq("stage clamped", hostile.lighthouseStage, #Config.LighthouseStages)
eq("only valid placements kept", #hostile.placements, 1)
eq("valid placement preserved", hostile.placements[1].id, "ok-1")
check("guest help honoured when boolean true", hostile.allowHelp)
eq("stats clamped", hostile.stats.gathered, 0)
eq("stats floored", hostile.stats.crafted, 12)
eq("profile version normalised", hostile.version, 2)

local legacy = sanitize({ inventory = { plank = 3 }, lighthouseStage = 1 })
eq("legacy profile migrates inventory", legacy.inventory.plank, 3)
eq("legacy profile migrates stage", legacy.lighthouseStage, 1)
eq("legacy profile gets placements table", #legacy.placements, 0)

-- Duplicate-reward safety at the logic level: spending the same cost twice
-- only works while the balance covers it.
local dupe = { plank = 6, stone = 4 }
check("first lighthouse spend ok", Logic.spend(dupe, Config.LighthouseStages[1].cost))
check("replayed lighthouse spend rejected", not Logic.spend(dupe, Config.LighthouseStages[1].cost))

-- Profile v2: discoveries, missions, cosmetics, receipts
local v2 = sanitize({
	version = 1,
	inventory = { copper = 5 },
	discoveries = { quietCove = true, fakePlace = true, oldStones = "yes" },
	claimedMissions = { firstGather = true, cheat = true },
	ownedCosmetics = { driftwoodSail = true, harbourHouseStyle = true },
	equippedCosmetic = "driftwoodSail",
	processedReceipts = { "r1", "r1", "", 42 },
})
eq("v1 profile migrates to v2", v2.version, 2)
check("valid discovery kept", v2.discoveries.quietCove == true)
check("unknown discovery dropped", v2.discoveries.fakePlace == nil)
check("non-boolean discovery dropped", v2.discoveries.oldStones == nil)
check("valid claimed mission kept", v2.claimedMissions.firstGather == true)
check("unknown mission dropped", v2.claimedMissions.cheat == nil)
eq("equipped owned cosmetic kept", v2.equippedCosmetic, "driftwoodSail")
eq("receipts deduplicated and cleaned", #v2.processedReceipts, 1)
local unownedEquip = sanitize({ equippedCosmetic = "starChartSail", ownedCosmetics = {} })
check("equipping unowned cosmetic cleared", unownedEquip.equippedCosmetic == nil)

-- Catalogue integrity: proposals have no product IDs, allowlists empty
for _, proposal in Catalog.ProductProposals do
	check("proposal " .. proposal.name .. " grants real cosmetic", Catalog.Cosmetics[proposal.grantsCosmetic] ~= nil)
	check("proposal " .. proposal.name .. " has no invented product id", proposal.productId == nil)
	eq("proposal " .. proposal.name .. " marked proposed", proposal.status, "PROPOSED")
end
local allowlistCount = 0
for _ in Catalog.ProductAllowlist do
	allowlistCount += 1
end
eq("product allowlist empty until approval", allowlistCount, 0)

-- Commerce receipt decisions
local commerceProfile = sanitize(nil)
local allowlist = { [12345] = "harbourHouseStyle" }
local receipt = { PurchaseId = "purchase-1", PlayerId = 777, ProductId = 12345 }
eq("valid receipt grants", Commerce.decide(commerceProfile, receipt, 777, allowlist, Catalog.Cosmetics).action, "grant")
Commerce.applyGrant(commerceProfile, receipt, "harbourHouseStyle")
check("grant records cosmetic", commerceProfile.ownedCosmetics.harbourHouseStyle == true)
eq("replayed receipt is idempotent", Commerce.decide(commerceProfile, receipt, 777, allowlist, Catalog.Cosmetics).action, "already_processed")
eq("unknown product never grants", Commerce.decide(commerceProfile, { PurchaseId = "x", PlayerId = 777, ProductId = 999 }, 777, allowlist, Catalog.Cosmetics).action, "unknown_product")
eq("wrong player receipt invalid", Commerce.decide(commerceProfile, receipt, 888, allowlist, Catalog.Cosmetics).action, "invalid")
eq("malformed receipt invalid", Commerce.decide(commerceProfile, { PurchaseId = "", PlayerId = 777, ProductId = 12345 }, 777, allowlist, Catalog.Cosmetics).action, "invalid")
eq("empty allowlist grants nothing", Commerce.decide(commerceProfile, receipt, 777, Catalog.ProductAllowlist, Catalog.Cosmetics).action, "unknown_product")

-- Missions and discoveries reference real rewards
for missionId, mission in Config.Missions do
	for itemId in mission.reward do
		check("mission " .. missionId .. " reward " .. itemId, Config.Items[itemId] ~= nil)
	end
	if mission.grantsCosmetic then
		check("mission " .. missionId .. " cosmetic exists", Catalog.Cosmetics[mission.grantsCosmetic] ~= nil)
	end
end
for discoveryId, def in Config.Discoveries do
	for itemId in def.reward do
		check("discovery " .. discoveryId .. " reward " .. itemId, Config.Items[itemId] ~= nil)
	end
end


-- Audit regressions (2026-12-31)
check("canAddAll fits", Logic.canAddAll({ plank = 1 }, { plank = 2 }, { plank = 10 }))
check("canAddAll blocks overflow reward", not Logic.canAddAll({ plank = 9 }, { plank = 2 }, { plank = 10 }))
check("capacity is bounded", Config.MaxPlayers == 8)
local manyReceipts = {}
for i = 1, 250 do
	table.insert(manyReceipts, "receipt-" .. i)
end
local capped = sanitize({ processedReceipts = manyReceipts })
eq("receipt cap keeps 200", #capped.processedReceipts, 200)
eq("receipt cap keeps newest", capped.processedReceipts[200], "receipt-250")
eq("receipt cap drops oldest", capped.processedReceipts[1], "receipt-51")
local offGrid = sanitize({ placements = { { id = "a", structureId = "fence", x = 5.3, z = -7.1, rotation = 0 } } })
eq("loaded placement snapped x", offGrid.placements[1].x, 4)
eq("loaded placement snapped z", offGrid.placements[1].z, -8)

print(string.format("\n%d passed, %d failed", passed, failed))
if failed > 0 then
	error(failed .. " test(s) failed")
end
