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
local Systems = require("../src/shared/Systems")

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
eq("profile version normalised", hostile.version, 3)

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
eq("v1 profile migrates to v3", v2.version, 3)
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

-- Improvement round (2026-12-31): Systems + profile v3 ----------------------
-- Validation helpers
check("validId accepts normal id", Systems.validId("plank"))
check("validId rejects empty", not Systems.validId(""))
check("validId rejects overlong", not Systems.validId(string.rep("x", 65)))
check("validId rejects number", not Systems.validId(42))
check("validInt in range", Systems.validInt(5, 1, 10))
check("validInt rejects fraction", not Systems.validInt(5.5, 1, 10))
check("validInt rejects NaN", not Systems.validInt(0 / 0, 1, 10))

-- Token bucket: burst allowed, sustained spam capped, refill works
local bucket = Systems.newBucket(6, 0)
local burst = 0
for _ = 1, 10 do
	if Systems.takeToken(bucket, 0, 6, 2.5) then burst += 1 end
end
eq("bucket allows burst of capacity", burst, 6)
check("bucket refills over time", Systems.takeToken(bucket, 1, 6, 2.5))
check("bucket rejects backwards clock abuse", not Systems.takeToken(Systems.newBucket(0, 0), 0, 0, 2.5))

-- Settings sanitising
local cleanSettings = Systems.sanitizeSettings({ textScale = 50, highContrast = "yes", captions = false })
eq("textScale snaps to max step", cleanSettings.textScale, 1.3)
eq("highContrast only true boolean", cleanSettings.highContrast, false)
eq("captions can be off", cleanSettings.captions, false)
eq("settings default captions on", Systems.sanitizeSettings(nil).captions, true)
eq("nextTextScale cycles", Systems.nextTextScale(1.3), 0.9)
eq("nextTextScale steps up", Systems.nextTextScale(1), 1.15)

-- Compass
eq("bearing north", Systems.bearingDeg(0, 0, 0, -10), 0)
eq("bearing east", Systems.bearingDeg(0, 0, 10, 0), 90)
eq("bearing south", Systems.bearingDeg(0, 0, 0, 10), 180)
eq("cardinal NE", Systems.cardinal(45), "NE")
eq("cardinal wraps", Systems.cardinal(359), "N")
local _, aheadWords = Systems.relativeDirection(0, 10)
eq("relative ahead", aheadWords, "ahead")
local _, rightWords = Systems.relativeDirection(0, 90)
eq("relative right", rightWords, "to your right")
local _, behindWords = Systems.relativeDirection(0, 180)
eq("relative behind", behindWords, "behind you")
check("distance text metres", string.find(Systems.distanceText(100), "m") ~= nil)
eq("distance text invalid", Systems.distanceText(-1), "")

-- Tutorial hints follow progress and dismissal
eq("tutorial starts at gather", Systems.tutorialHint({ gathered = 0, crafted = 0, built = 0 }, 0, false).id, "gather")
eq("tutorial moves to craft", Systems.tutorialHint({ gathered = 9, crafted = 0, built = 0 }, 0, false).id, "craft")
eq("tutorial moves to restore", Systems.tutorialHint({ gathered = 9, crafted = 2, built = 0 }, 0, false).id, "restore")
eq("tutorial ends after sailing", Systems.tutorialHint({ gathered = 9, crafted = 2, built = 1, visitsMade = 1 }, 1, false), nil)
eq("tutorial dismissed hides", Systems.tutorialHint({ gathered = 0 }, 0, true), nil)

-- Daily goals: deterministic, distinct, sane pool
local goalsA = Systems.dailyGoals("2026-12-31", Config.DailyGoalPool, 3)
local goalsB = Systems.dailyGoals("2026-12-31", Config.DailyGoalPool, 3)
eq("daily goals count", #goalsA, 3)
eq("daily goals deterministic", goalsA[1].id, goalsB[1].id)
check("daily goals distinct", goalsA[1].id ~= goalsA[2].id and goalsA[2].id ~= goalsA[3].id)
local goalsNextDay = Systems.dailyGoals("2027-01-01", Config.DailyGoalPool, 3)
check("daily goals rotate by date", goalsA[1].id ~= goalsNextDay[1].id or goalsA[2].id ~= goalsNextDay[2].id)
for _, goal in Config.DailyGoalPool do
	check("daily goal " .. goal.id .. " target positive", goal.target > 0)
	for itemId in goal.reward do
		check("daily goal " .. goal.id .. " reward exists", Config.Items[itemId] ~= nil)
	end
end
eq("daily progress from baseline", Systems.dailyProgress(15, 10), 5)
eq("daily progress never negative", Systems.dailyProgress(5, 10), 0)

-- Crafting helpers
local missing = Systems.missingMaterials({ driftwood = 1 }, { driftwood = 2, fiber = 2 }, Config.ItemOrder)
eq("missing count", #missing, 2)
eq("missing short amount", missing[1].short, 1)
eq("maxCraftable by materials", Systems.maxCraftable({ driftwood = 9 }, { driftwood = 2 }, "plank", 1, 999, 10), 4)
eq("maxCraftable by batch cap", Systems.maxCraftable({ driftwood = 99 }, { driftwood = 2 }, "plank", 1, 999, 10), 10)
eq("maxCraftable by bag room", Systems.maxCraftable({ driftwood = 99, plank = 998 }, { driftwood = 2 }, "plank", 1, 999, 10), 1)

-- Fishing pity + shell chance
eq("fish pity guarantees catch", Systems.fishOutcome(0.99, 3), "fish")
eq("fish normal catch", Systems.fishOutcome(0.1, 0), "fish")
eq("fish shell chance", Systems.fishOutcome(0.68, 0), "shell")
eq("fish miss", Systems.fishOutcome(0.9, 0), "miss")

-- Building QoL + movement sanity
eq("nextRotation wraps", Systems.nextRotation(270), 0)
check("undo window open", Systems.undoWindowOpen(100, 120, 30))
check("undo window closed", not Systems.undoWindowOpen(100, 131, 30))
check("movement walk plausible", Systems.movementPlausible(32, 2, 55, 45))
check("movement teleport implausible", not Systems.movementPlausible(500, 2, 55, 45))
check("movement no evidence passes", Systems.movementPlausible(500, 0, 55, 45))

-- Sign cleanup
eq("sign trims and collapses", Systems.sanitizeSign("  hello   island  "), "hello island")
eq("sign strips controls", Systems.sanitizeSign("a\nb\tc"), "a b c")
eq("sign caps length", #Systems.sanitizeSign(string.rep("x", 100), 48), 48)
eq("sign rejects non-string", Systems.sanitizeSign(42), "")

-- Stats text
eq("completion percent", Systems.completionPercent(3, 6), 50)
eq("completion empty total", Systems.completionPercent(0, 0), 100)
eq("playtime hours", Systems.formatPlaytime(3900), "1h 05m")
eq("playtime minutes", Systems.formatPlaytime(600), "10m")
check("welcome back after days", Systems.welcomeBack(1000000, 1000000 + 3 * 86400) ~= nil)
eq("no welcome back same day", Systems.welcomeBack(1000000, 1000000 + 3600), nil)

-- State fingerprint diffing
local fp1 = Systems.stateFingerprint({ a = 1, b = { c = "x" } })
local fp2 = Systems.stateFingerprint({ b = { c = "x" }, a = 1 })
eq("fingerprint order independent", fp1, fp2)
check("fingerprint detects change", fp1 ~= Systems.stateFingerprint({ a = 2, b = { c = "x" } }))

-- Friendly errors
check("friendly error known code", Systems.friendlyError("overlap") ~= "Something went wrong. Try again.")
eq("friendly error fallback", Systems.friendlyError("nope"), "Something went wrong. Try again.")

-- Profile v3 sections survive hostile input
local v3 = sanitize({
	settings = { textScale = 99, highContrast = true, captions = "no" },
	blockedUserIds = { ["123"] = true, ["abc"] = true, ["456"] = "yes" },
	islandSign = string.rep("y", 80),
	favoriteStructures = { fence = true, nope = true },
	tutorialDismissed = true,
	daily = { date = "2026-12-31", baseline = { gathered = 5 }, claimed = { gather12 = true } },
	lastSeen = 1798761600,
	stats = { fishCaught = 7, visitsMade = 2, wavesSent = 3, playtimeSeconds = 600 },
})
eq("v3 settings snapped", v3.settings.textScale, 1.3)
eq("v3 high contrast kept", v3.settings.highContrast, true)
eq("v3 captions non-boolean defaults on", v3.settings.captions, true)
check("v3 blocked numeric id kept", v3.blockedUserIds["123"] == true)
check("v3 blocked non-numeric dropped", v3.blockedUserIds["abc"] == nil)
check("v3 blocked non-true dropped", v3.blockedUserIds["456"] == nil)
eq("v3 sign capped", #v3.islandSign, 48)
check("v3 favorite kept", v3.favoriteStructures.fence == true)
check("v3 favorite unknown dropped", v3.favoriteStructures.nope == nil)
eq("v3 tutorial dismissed kept", v3.tutorialDismissed, true)
eq("v3 daily date kept", v3.daily.date, "2026-12-31")
eq("v3 daily baseline kept", v3.daily.baseline.gathered, 5)
check("v3 daily claimed kept", v3.daily.claimed.gather12 == true)
eq("v3 fish stat kept", v3.stats.fishCaught, 7)
eq("v3 playtime kept", v3.stats.playtimeSeconds, 600)
local migrated = sanitize({ version = 2, inventory = { plank = 3 } })
eq("v2 profile migrates to v3", migrated.version, 3)
eq("v2 inventory preserved", migrated.inventory.plank, 3)
eq("v2 gets default settings", migrated.settings.textScale, 1)

print(string.format("\n%d passed, %d failed", passed, failed))
if failed > 0 then
	error(failed .. " test(s) failed")
end
