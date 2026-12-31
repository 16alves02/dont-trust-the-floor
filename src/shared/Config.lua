--!strict
-- WAYFARER. shared configuration. Pure data: no Roblox APIs, safe to unit test.

export type Cost = { [string]: number }
export type ItemDef = { name: string, description: string, maxStack: number }
export type RecipeDef = { name: string, output: string, outputAmount: number, cost: Cost }
export type StructureDef = {
	name: string,
	description: string,
	cost: Cost,
	footprint: number, -- half-extent in studs, used for overlap checks
	height: number,
}

local Config = {}

Config.GameName = "WAYFARER."
Config.ProfileVersion = 3
Config.DataStoreName = "WayfarerProfiles_v1"

Config.IslandSpacing = 500
Config.MaxPlayers = 8 -- enforced server capacity; ocean sized for 8 islands
Config.IslandRadius = 72
Config.BuildBounds = 44 -- local X/Z extent where placement is allowed
Config.GridSize = 4
Config.MaxPlacements = 60
Config.GatherDistance = 14
Config.BuildDistance = 60
Config.NodeRespawnSeconds = 40
Config.RemoteCooldownSeconds = 0.25
Config.SessionLockStaleSeconds = 240
Config.AutosaveSeconds = 90
-- Improvement round (2026-12-31): batch crafting, build undo, movement
-- sanity, token-bucket rate limits and island signs.
Config.CraftBatchMax = 10
Config.UndoWindowSeconds = 30
Config.SignMaxLength = 48
Config.MaxBlocked = 50
Config.MovementMaxSpeed = 55 -- studs/s; walk speed is 16, slack covers lag
Config.MovementSlack = 45
Config.RateBucketCapacity = 6
Config.RateRefillPerSecond = 2.5

Config.Items = {
	driftwood = { name = "Driftwood", description = "Salt-worn wood washed up on the shore.", maxStack = 999 },
	stone = { name = "Stone", description = "Solid island stone.", maxStack = 999 },
	fiber = { name = "Fiber", description = "Tough plant fiber for rope and weaving.", maxStack = 999 },
	plank = { name = "Plank", description = "Cut and smoothed driftwood.", maxStack = 999 },
	rope = { name = "Rope", description = "Braided fiber rope.", maxStack = 999 },
	brick = { name = "Stone Brick", description = "Shaped stone for lasting repairs.", maxStack = 999 },
	lantern = { name = "Lantern", description = "A warm light for paths and the lighthouse.", maxStack = 99 },
	copper = { name = "Copper", description = "Warm metal from Verdant Reach veins.", maxStack = 999 },
	herb = { name = "Verdant Herb", description = "Fragrant leaves from the Reach.", maxStack = 999 },
	shell = { name = "Shell", description = "A keepsake from the shore. Collectors love them.", maxStack = 999 },
	fish = { name = "Fish", description = "Caught off the dock at golden hour.", maxStack = 99 },
} :: { [string]: ItemDef }

Config.ItemOrder = { "driftwood", "stone", "fiber", "plank", "rope", "brick", "lantern", "copper", "herb", "shell", "fish" }

-- Resources that can be gathered from world nodes, and how much one gather gives.
Config.GatherYield = {
	driftwood = 2,
	stone = 2,
	fiber = 2,
	copper = 2,
	herb = 2,
	shell = 1,
} :: { [string]: number }

Config.Recipes = {
	plank = { name = "Plank", output = "plank", outputAmount = 1, cost = { driftwood = 2 } },
	rope = { name = "Rope", output = "rope", outputAmount = 1, cost = { fiber = 2 } },
	brick = { name = "Stone Brick", output = "brick", outputAmount = 1, cost = { stone = 2 } },
	lantern = { name = "Lantern", output = "lantern", outputAmount = 1, cost = { plank = 1, fiber = 2 } },
} :: { [string]: RecipeDef }

Config.RecipeOrder = { "plank", "rope", "brick", "lantern" }

Config.Structures = {
	workbench = {
		name = "Workbench",
		description = "A sturdy bench for island projects.",
		cost = { plank = 4 },
		footprint = 3,
		height = 3,
	},
	chest = {
		name = "Storage Chest",
		description = "Keep the island tidy.",
		cost = { plank = 6, rope = 1 },
		footprint = 2,
		height = 2.5,
	},
	lanternPost = {
		name = "Lantern Post",
		description = "Marks a path after dark.",
		cost = { plank = 2, lantern = 1 },
		footprint = 1,
		height = 7,
	},
	pathStone = {
		name = "Path Stone",
		description = "A flat stepping stone.",
		cost = { stone = 1 },
		footprint = 2,
		height = 0.4,
	},
	garden = {
		name = "Herb Garden",
		description = "A small bed of verdant herbs.",
		cost = { plank = 3, herb = 2 },
		footprint = 3,
		height = 1.6,
	},
	fountain = {
		name = "Copper Fountain",
		description = "A quiet fountain with copper trim.",
		cost = { brick = 4, copper = 3 },
		footprint = 3,
		height = 4,
	},
	campfire = {
		name = "Campfire",
		description = "A warm place to sit with visiting wayfarers.",
		cost = { stone = 4, driftwood = 3 },
		footprint = 3,
		height = 2,
	},
	shellChime = {
		name = "Shell Chime",
		description = "Shells that sing when the sea breeze passes.",
		cost = { shell = 5, rope = 1 },
		footprint = 1,
		height = 6,
	},
	fence = {
		name = "Fence",
		description = "A short driftwood fence.",
		cost = { plank = 2 },
		footprint = 3,
		height = 3,
	},
} :: { [string]: StructureDef }

Config.StructureOrder = { "workbench", "chest", "lanternPost", "pathStone", "fence", "garden", "fountain", "campfire", "shellChime" }

-- Lighthouse restoration stages. Stage 0 is the broken lighthouse.
Config.LighthouseStages = {
	{ name = "Clear and brace the base", cost = { plank = 6, stone = 4 } },
	{ name = "Rebuild the stonework", cost = { brick = 4, rope = 3 } },
	{ name = "Restore the light", cost = { lantern = 2, plank = 4 } },
}

Config.Objectives = {
	"Gather driftwood, stone and fiber. Craft planks, then restore the lighthouse base (6 planks, 4 stone).",
	"Craft stone bricks and rope. Rebuild the lighthouse stonework (4 bricks, 3 rope).",
	"Craft two lanterns. Restore the lighthouse light (2 lanterns, 4 planks).",
	"The lighthouse shines again. The dock route is open: visit other wayfarers and keep building your island.",
}


-- Discoveries recorded in the journal. Reward granted once, server-side.
Config.Discoveries = {
	quietCove = { title = "The Quiet Cove", text = "Someone carved a small spiral into this stone, long ago.", reward = { fiber = 2 } },
	oldStones = { title = "Old Stones", text = "Three standing stones face the lighthouse, as if waiting.", reward = { stone = 2 } },
	northLookout = { title = "North Lookout", text = "On a clear day, other islands shimmer on the horizon.", reward = { driftwood = 2 } },
	verdantRuins = { title = "Verdant Ruins", text = "A doorway with no house. The forest kept the rest.", reward = { herb = 3 } },
	copperVein = { title = "Copper Vein", text = "The rock glows warm where the copper runs.", reward = { copper = 3 } },
	keeperCache = { title = "Keeper's Cache", text = "A tin box, a dry match, and a note: mind the light.", reward = { plank = 2, rope = 1 } },
}
Config.DiscoveryOrder = { "quietCove", "oldStones", "northLookout", "verdantRuins", "copperVein", "keeperCache" }

-- Missions: progress is derived from server stats; rewards claimed once.
-- kind: gathered | crafted | built | restored | discoveries | lighthouseStage
Config.Missions = {
	firstGather = { title = "Gather 10 resources", kind = "gathered", target = 10, reward = { fiber = 4 } },
	firstCraft = { title = "Craft 5 items", kind = "crafted", target = 5, reward = { plank = 2 } },
	firstBuild = { title = "Build 3 structures", kind = "built", target = 3, reward = { lantern = 1 } },
	lighthouseLit = { title = "Restore the lighthouse", kind = "lighthouseStage", target = 3, reward = { copper = 4 }, grantsCosmetic = "driftwoodSail" },
	explorer = { title = "Find 4 discoveries", kind = "discoveries", target = 4, reward = { herb = 4 }, grantsCosmetic = "verdantCloak" },
	keeper = { title = "Find every discovery", kind = "discoveries", target = 6, reward = { copper = 6 }, grantsCosmetic = "keeperLantern" },
}
Config.MissionOrder = { "firstGather", "firstCraft", "firstBuild", "lighthouseLit", "explorer", "keeper" }

Config.Expedition = {
	name = "Verdant Reach",
	unlockStage = 1,
	origin = { x = 0, y = 0, z = -900 },
}

-- Gentle daily goals: deterministic per date, small earnable rewards,
-- no streaks and no penalty for skipping. See Systems.dailyGoals.
Config.DailyGoalPool = {
	{ id = "gather12", title = "Gather 12 resources", kind = "gathered", target = 12, reward = { fiber = 3 } },
	{ id = "craft4", title = "Craft 4 items", kind = "crafted", target = 4, reward = { plank = 2 } },
	{ id = "build2", title = "Build 2 structures", kind = "built", target = 2, reward = { stone = 4 } },
	{ id = "fish2", title = "Catch 2 fish at the dock", kind = "fishCaught", target = 2, reward = { shell = 2 } },
	{ id = "sail1", title = "Sail somewhere once", kind = "visitsMade", target = 1, reward = { driftwood = 4 } },
	{ id = "gather25", title = "Gather 25 resources", kind = "gathered", target = 25, reward = { rope = 1 } },
	{ id = "craft8", title = "Craft 8 items", kind = "crafted", target = 8, reward = { brick = 2 } },
	{ id = "wave2", title = "Wave to another wayfarer twice", kind = "wavesSent", target = 2, reward = { herb = 2 } },
}

return Config
