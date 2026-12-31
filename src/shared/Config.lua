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
Config.ProfileVersion = 1
Config.DataStoreName = "WayfarerProfiles_v1"

Config.IslandSpacing = 500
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

Config.Items = {
	driftwood = { name = "Driftwood", description = "Salt-worn wood washed up on the shore.", maxStack = 999 },
	stone = { name = "Stone", description = "Solid island stone.", maxStack = 999 },
	fiber = { name = "Fiber", description = "Tough plant fiber for rope and weaving.", maxStack = 999 },
	plank = { name = "Plank", description = "Cut and smoothed driftwood.", maxStack = 999 },
	rope = { name = "Rope", description = "Braided fiber rope.", maxStack = 999 },
	brick = { name = "Stone Brick", description = "Shaped stone for lasting repairs.", maxStack = 999 },
	lantern = { name = "Lantern", description = "A warm light for paths and the lighthouse.", maxStack = 99 },
} :: { [string]: ItemDef }

Config.ItemOrder = { "driftwood", "stone", "fiber", "plank", "rope", "brick", "lantern" }

-- Resources that can be gathered from world nodes, and how much one gather gives.
Config.GatherYield = {
	driftwood = 2,
	stone = 2,
	fiber = 2,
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
	fence = {
		name = "Fence",
		description = "A short driftwood fence.",
		cost = { plank = 2 },
		footprint = 3,
		height = 3,
	},
} :: { [string]: StructureDef }

Config.StructureOrder = { "workbench", "chest", "lanternPost", "pathStone", "fence" }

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

return Config
