--!strict
-- Versioned player profile: defaults, validation and migration.
-- Pure module (no Roblox APIs) so persistence rules are unit testable.
-- Stored data is always treated as untrusted.

local Profile = {}

export type ProfileData = {
	version: number,
	inventory: { [string]: number },
	lighthouseStage: number,
	placements: { { id: string, structureId: string, x: number, z: number, rotation: number } },
	allowVisits: boolean,
	allowHelp: boolean,
	discoveries: { [string]: boolean },
	claimedMissions: { [string]: boolean },
	ownedCosmetics: { [string]: boolean },
	equippedCosmetic: string?,
	processedReceipts: { string },
	stats: {
		gathered: number,
		crafted: number,
		built: number,
		restored: number,
		fishCaught: number,
		visitsMade: number,
		wavesSent: number,
		playtimeSeconds: number,
	},
	-- v3 (2026-12-31): accessibility settings, social safety, daily goals.
	settings: {
		textScale: number,
		highContrast: boolean,
		reduceMotion: boolean,
		captions: boolean,
		visualCues: boolean,
	},
	blockedUserIds: { [string]: boolean },
	islandSign: string,
	favoriteStructures: { [string]: boolean },
	tutorialDismissed: boolean,
	daily: { date: string, baseline: { [string]: number }, claimed: { [string]: boolean } },
	lastSeen: number,
}

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

local function clampInt(value: any, minValue: number, maxValue: number, fallback: number): number
	if not isFiniteNumber(value) then
		return fallback
	end
	return math.clamp(math.floor(value), minValue, maxValue)
end

function Profile.default(itemIds: { string }): ProfileData
	local inventory = {}
	for _, itemId in itemIds do
		inventory[itemId] = 0
	end
	return {
		version = 3,
		inventory = inventory,
		lighthouseStage = 0,
		placements = {},
		allowVisits = true,
		allowHelp = false,
		discoveries = {},
		claimedMissions = {},
		ownedCosmetics = {},
		equippedCosmetic = nil,
		processedReceipts = {},
		stats = {
			gathered = 0,
			crafted = 0,
			built = 0,
			restored = 0,
			fishCaught = 0,
			visitsMade = 0,
			wavesSent = 0,
			playtimeSeconds = 0,
		},
		settings = { textScale = 1, highContrast = false, reduceMotion = false, captions = true, visualCues = true },
		blockedUserIds = {},
		islandSign = "",
		favoriteStructures = {},
		tutorialDismissed = false,
		daily = { date = "", baseline = {}, claimed = {} },
		lastSeen = 0,
	}
end

-- Returns a clean profile built from untrusted stored data.
-- Unknown items/structures are dropped, numbers are clamped, and any
-- malformed section falls back to defaults instead of failing the load.
function Profile.sanitize(
	raw: any,
	itemIds: { string },
	maxStacks: { [string]: number },
	structureIds: { [string]: any },
	maxPlacements: number,
	buildBounds: number,
	maxStage: number,
	validIds: { [string]: { [string]: any } }?
): ProfileData
	local profile = Profile.default(itemIds)
	if type(raw) ~= "table" then
		return profile
	end

	-- Migration: v0/v1 had inventory + stage; v2 added journal/commerce;
	-- v3 adds settings/social/daily. Missing sections keep v3 defaults.
	profile.version = 3

	if type(raw.inventory) == "table" then
		for _, itemId in itemIds do
			profile.inventory[itemId] = clampInt(raw.inventory[itemId], 0, maxStacks[itemId] or 999, 0)
		end
	end

	profile.lighthouseStage = clampInt(raw.lighthouseStage, 0, maxStage, 0)
	profile.allowVisits = raw.allowVisits ~= false
	profile.allowHelp = raw.allowHelp == true

	if type(raw.stats) == "table" then
		profile.stats.gathered = clampInt(raw.stats.gathered, 0, 100000000, 0)
		profile.stats.crafted = clampInt(raw.stats.crafted, 0, 100000000, 0)
		profile.stats.built = clampInt(raw.stats.built, 0, 100000000, 0)
		profile.stats.restored = clampInt(raw.stats.restored, 0, 100000000, 0)
		profile.stats.fishCaught = clampInt(raw.stats.fishCaught, 0, 100000000, 0)
		profile.stats.visitsMade = clampInt(raw.stats.visitsMade, 0, 100000000, 0)
		profile.stats.wavesSent = clampInt(raw.stats.wavesSent, 0, 100000000, 0)
		profile.stats.playtimeSeconds = clampInt(raw.stats.playtimeSeconds, 0, 1000000000, 0)
	end

	-- Settings are re-validated here too (stored data is untrusted);
	-- textScale snaps to the same steps Systems.sanitizeSettings uses.
	if type(raw.settings) == "table" then
		local steps = { 0.9, 1, 1.15, 1.3 }
		if isFiniteNumber(raw.settings.textScale) then
			local best, bestDistance = 1, math.huge
			for _, step in steps do
				local distance = math.abs(step - raw.settings.textScale)
				if distance < bestDistance then
					bestDistance = distance
					best = step
				end
			end
			profile.settings.textScale = best
		end
		profile.settings.highContrast = raw.settings.highContrast == true
		profile.settings.reduceMotion = raw.settings.reduceMotion == true
		profile.settings.captions = raw.settings.captions ~= false
		profile.settings.visualCues = raw.settings.visualCues ~= false
	end

	if type(raw.blockedUserIds) == "table" then
		local count = 0
		for userId, value in raw.blockedUserIds do
			if value == true and type(userId) == "string" and tonumber(userId) ~= nil and count < 50 then
				profile.blockedUserIds[userId] = true
				count += 1
			end
		end
	end

	if type(raw.islandSign) == "string" then
		local sign = string.gsub(raw.islandSign, "[%z-W]", " ")
		profile.islandSign = string.sub(sign, 1, 48)
	end

	if type(raw.favoriteStructures) == "table" then
		for structureId, value in raw.favoriteStructures do
			if value == true and type(structureId) == "string" and structureIds[structureId] ~= nil then
				profile.favoriteStructures[structureId] = true
			end
		end
	end

	profile.tutorialDismissed = raw.tutorialDismissed == true
	profile.lastSeen = clampInt(raw.lastSeen, 0, 4102444800, 0)

	if type(raw.daily) == "table" and type(raw.daily.date) == "string" and #raw.daily.date <= 10 then
		profile.daily.date = raw.daily.date
		if type(raw.daily.baseline) == "table" then
			for kind, value in raw.daily.baseline do
				if type(kind) == "string" and #kind <= 32 then
					profile.daily.baseline[kind] = clampInt(value, 0, 100000000, 0)
				end
			end
		end
		if type(raw.daily.claimed) == "table" then
			for goalId, value in raw.daily.claimed do
				if value == true and type(goalId) == "string" and #goalId <= 64 then
					profile.daily.claimed[goalId] = true
				end
			end
		end
	end

	if type(raw.placements) == "table" then
		local seenIds: { [string]: boolean } = {}
		for _, entry in raw.placements do
			if #profile.placements >= maxPlacements then
				break
			end
			if
				type(entry) == "table"
				and type(entry.id) == "string"
				and #entry.id > 0
				and #entry.id <= 64
				and not seenIds[entry.id]
				and type(entry.structureId) == "string"
				and structureIds[entry.structureId] ~= nil
				and isFiniteNumber(entry.x)
				and isFiniteNumber(entry.z)
				and math.abs(entry.x) <= buildBounds
				and math.abs(entry.z) <= buildBounds
			then
				local rotation = clampInt(entry.rotation, 0, 270, 0)
				if rotation ~= 0 and rotation ~= 90 and rotation ~= 180 and rotation ~= 270 then
					rotation = 0
				end
				seenIds[entry.id] = true
				table.insert(profile.placements, {
					id = entry.id,
					structureId = entry.structureId,
					x = math.round(entry.x / 4) * 4,
					z = math.round(entry.z / 4) * 4,
					rotation = rotation,
				})
			end
		end
	end

	if validIds then
		local function cleanSet(rawSet: any, valid: { [string]: any }?): { [string]: boolean }
			local out: { [string]: boolean } = {}
			if type(rawSet) == "table" and valid then
				for id, value in rawSet do
					if value == true and type(id) == "string" and valid[id] ~= nil then
						out[id] = true
					end
				end
			end
			return out
		end
		profile.discoveries = cleanSet(raw.discoveries, validIds.discoveries)
		profile.claimedMissions = cleanSet(raw.claimedMissions, validIds.missions)
		profile.ownedCosmetics = cleanSet(raw.ownedCosmetics, validIds.cosmetics)
		if
			type(raw.equippedCosmetic) == "string"
			and profile.ownedCosmetics[raw.equippedCosmetic]
		then
			profile.equippedCosmetic = raw.equippedCosmetic
		end
		if type(raw.processedReceipts) == "table" then
			local seen: { [string]: boolean } = {}
			-- Keep the newest receipts when capping, never the oldest.
			for index = #raw.processedReceipts, 1, -1 do
				local id = raw.processedReceipts[index]
				if type(id) == "string" and #id > 0 and #id <= 128 and not seen[id] and #profile.processedReceipts < 200 then
					seen[id] = true
					table.insert(profile.processedReceipts, id)
				end
			end
			local chronological = {}
			for index = #profile.processedReceipts, 1, -1 do
				table.insert(chronological, profile.processedReceipts[index])
			end
			profile.processedReceipts = chronological
		end
	end

	return profile
end

return Profile
