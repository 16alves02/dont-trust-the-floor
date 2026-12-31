--!strict
-- Pure commerce entitlement logic. No Roblox APIs: the server feeds real
-- MarketplaceService receipts in, this module decides safely.
-- Idempotent: a receipt id grants at most once, unknown products never
-- grant, malformed receipts never grant.

local Commerce = {}

export type Receipt = {
	PurchaseId: any,
	PlayerId: any,
	ProductId: any,
}

export type Decision = {
	action: string, -- "grant" | "already_processed" | "unknown_product" | "invalid"
	cosmeticId: string?,
}

local MAX_PROCESSED_RECEIPTS = 200

function Commerce.decide(
	profile: any,
	receipt: Receipt,
	expectedPlayerId: number,
	allowlist: { [number]: string },
	validCosmetics: { [string]: any }
): Decision
	if type(profile) ~= "table" or type(receipt) ~= "table" then
		return { action = "invalid" }
	end
	if type(receipt.PurchaseId) ~= "string" or #receipt.PurchaseId == 0 or #receipt.PurchaseId > 128 then
		return { action = "invalid" }
	end
	if receipt.PlayerId ~= expectedPlayerId then
		return { action = "invalid" }
	end
	if type(receipt.ProductId) ~= "number" or receipt.ProductId ~= math.floor(receipt.ProductId) then
		return { action = "invalid" }
	end
	local cosmeticId = allowlist[receipt.ProductId]
	if cosmeticId == nil or validCosmetics[cosmeticId] == nil then
		return { action = "unknown_product" }
	end
	if type(profile.processedReceipts) == "table" then
		for _, id in profile.processedReceipts do
			if id == receipt.PurchaseId then
				return { action = "already_processed", cosmeticId = cosmeticId }
			end
		end
	end
	return { action = "grant", cosmeticId = cosmeticId }
end

-- Applies a grant decision. Call only after decide() returned "grant",
-- and persist the profile before telling Roblox the purchase is granted.
function Commerce.applyGrant(profile: any, receipt: Receipt, cosmeticId: string)
	if type(profile.ownedCosmetics) ~= "table" then
		profile.ownedCosmetics = {}
	end
	if type(profile.processedReceipts) ~= "table" then
		profile.processedReceipts = {}
	end
	profile.ownedCosmetics[cosmeticId] = true
	table.insert(profile.processedReceipts, receipt.PurchaseId)
	while #profile.processedReceipts > MAX_PROCESSED_RECEIPTS do
		table.remove(profile.processedReceipts, 1)
	end
end

return Commerce
