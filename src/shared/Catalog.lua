--!strict
-- Cosmetic catalogue and PROPOSED premium products.
-- No product IDs exist yet: nothing here can be bought, and the server
-- allowlist stays empty until products are created in Creator Dashboard
-- and explicitly approved by the owner. Prices are proposals only.

local Catalog = {}

export type CosmeticDef = {
	name: string,
	category: string,
	description: string,
	source: string, -- "earnable" or "premium_proposed"
}

Catalog.Cosmetics = {
	-- Earnable through play. Free players can express themselves too.
	driftwoodSail = {
		name = "Driftwood Sail",
		category = "boat",
		description = "A patched sail earned by restoring the lighthouse.",
		source = "earnable",
	},
	verdantCloak = {
		name = "Verdant Cloak",
		category = "character",
		description = "Woven from Verdant Reach fiber.",
		source = "earnable",
	},
	keeperLantern = {
		name = "Keeper's Lantern Skin",
		category = "tool",
		description = "The lighthouse keeper's warm glass.",
		source = "earnable",
	},
	-- Premium proposals. Not purchasable until approved and configured.
	harbourHouseStyle = {
		name = "Harbour House Style",
		category = "island",
		description = "Whitewash and teal architectural theme for island structures.",
		source = "premium_proposed",
	},
	emberGardenSet = {
		name = "Ember Garden Set",
		category = "island",
		description = "Warm stone, copper and glowing garden decorations.",
		source = "premium_proposed",
	},
	starChartSail = {
		name = "Star Chart Sail",
		category = "boat",
		description = "A deep blue sail charted with constellations.",
		source = "premium_proposed",
	},
	wayfarerOutfit = {
		name = "Wayfarer Outfit",
		category = "character",
		description = "Coat, satchel and compass charm.",
		source = "premium_proposed",
	},
} :: { [string]: CosmeticDef }

Catalog.CosmeticOrder = {
	"driftwoodSail",
	"verdantCloak",
	"keeperLantern",
	"harbourHouseStyle",
	"emberGardenSet",
	"starChartSail",
	"wayfarerOutfit",
}

export type ProductProposal = {
	name: string,
	kind: string, -- "game_pass" or "developer_product"
	grantsCosmetic: string,
	priceProposalRobux: number,
	status: string,
	productId: number?,
}

-- PROPOSED only. productId stays nil until Creator Dashboard setup and
-- owner approval. The server must never grant from this table directly.
Catalog.ProductProposals = {
	{
		name = "Harbour House Style Pass",
		kind = "game_pass",
		grantsCosmetic = "harbourHouseStyle",
		priceProposalRobux = 199,
		status = "PROPOSED",
		productId = nil,
	},
	{
		name = "Star Chart Sail Pass",
		kind = "game_pass",
		grantsCosmetic = "starChartSail",
		priceProposalRobux = 149,
		status = "PROPOSED",
		productId = nil,
	},
	{
		name = "Ember Garden Bundle",
		kind = "developer_product",
		grantsCosmetic = "emberGardenSet",
		priceProposalRobux = 249,
		status = "PROPOSED",
		productId = nil,
	},
	{
		name = "Wayfarer Outfit Bundle",
		kind = "developer_product",
		grantsCosmetic = "wayfarerOutfit",
		priceProposalRobux = 299,
		status = "PROPOSED",
		productId = nil,
	},
} :: { ProductProposal }

-- Server allowlist: productId -> cosmeticId. Empty until real products
-- exist and the owner approves activation.
Catalog.ProductAllowlist = {} :: { [number]: string }
Catalog.GamePassAllowlist = {} :: { [number]: string }

return Catalog
