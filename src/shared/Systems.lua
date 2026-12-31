--!strict
-- WAYFARER. pure systems logic (2026-12-31 improvement round).
-- No Roblox APIs and no requires: everything here is unit tested with Lune.
-- Covers accessibility settings, compass/objective guidance, onboarding,
-- ethical daily goals, remote validation, rate limiting, fishing pity,
-- crafting helpers, movement sanity and friendly error text.

local Systems = {}

local function isFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end
Systems.isFiniteNumber = isFiniteNumber

-- Remote argument validation -------------------------------------------------

function Systems.validId(value: any, maxLength: number?): boolean
	return type(value) == "string" and #value > 0 and #value <= (maxLength or 64)
end

function Systems.validInt(value: any, minValue: number, maxValue: number): boolean
	return isFiniteNumber(value) and value == math.floor(value) and value >= minValue and value <= maxValue
end

function Systems.clampInt(value: any, minValue: number, maxValue: number, fallback: number): number
	if not isFiniteNumber(value) then
		return fallback
	end
	return math.clamp(math.floor(value), minValue, maxValue)
end

-- Token bucket rate limiting -------------------------------------------------
-- Allows a small burst (real players tap fast) but caps sustained abuse,
-- unlike a flat cooldown which punishes both equally.

export type Bucket = { tokens: number, last: number }

function Systems.newBucket(capacity: number, now: number): Bucket
	return { tokens = capacity, last = now }
end

function Systems.takeToken(bucket: Bucket, now: number, capacity: number, refillPerSecond: number): boolean
	if not isFiniteNumber(now) or capacity <= 0 or refillPerSecond <= 0 then
		return false
	end
	local elapsed = math.max(0, now - bucket.last)
	bucket.tokens = math.min(capacity, bucket.tokens + elapsed * refillPerSecond)
	bucket.last = now
	if bucket.tokens < 1 then
		return false
	end
	bucket.tokens -= 1
	return true
end

-- Accessibility settings -----------------------------------------------------

export type Settings = {
	textScale: number,
	highContrast: boolean,
	reduceMotion: boolean,
	captions: boolean,
	visualCues: boolean,
}

Systems.TextScaleSteps = { 0.9, 1, 1.15, 1.3 }

function Systems.defaultSettings(): Settings
	return { textScale = 1, highContrast = false, reduceMotion = false, captions = true, visualCues = true }
end

-- Untrusted input (stored profile or remote argument) -> safe settings.
-- textScale snaps to a known step so a client cannot send 50x text.
function Systems.sanitizeSettings(raw: any): Settings
	local settings = Systems.defaultSettings()
	if type(raw) ~= "table" then
		return settings
	end
	if isFiniteNumber(raw.textScale) then
		local best = 1
		local bestDistance = math.huge
		for _, step in Systems.TextScaleSteps do
			local distance = math.abs(step - raw.textScale)
			if distance < bestDistance then
				bestDistance = distance
				best = step
			end
		end
		settings.textScale = best
	end
	settings.highContrast = raw.highContrast == true
	settings.reduceMotion = raw.reduceMotion == true
	settings.captions = raw.captions ~= false
	settings.visualCues = raw.visualCues ~= false
	return settings
end

function Systems.nextTextScale(current: number): number
	for index, step in Systems.TextScaleSteps do
		if math.abs(step - current) < 0.001 then
			return Systems.TextScaleSteps[(index % #Systems.TextScaleSteps) + 1]
		end
	end
	return 1
end

-- Compass and objective guidance ---------------------------------------------
-- Bearing convention: 0 = north (-Z), 90 = east (+X), clockwise.

function Systems.bearingDeg(fromX: number, fromZ: number, toX: number, toZ: number): number
	local dx = toX - fromX
	local dz = toZ - fromZ
	if dx == 0 and dz == 0 then
		return 0
	end
	local deg = math.deg(math.atan2(dx, -dz))
	return (deg + 360) % 360
end

local CARDINALS = { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }

function Systems.cardinal(deg: number): string
	local index = math.floor(((deg % 360) + 22.5) / 45) % 8
	return CARDINALS[index + 1]
end

-- Relative direction from the way the camera faces to the target.
-- Returns an arrow glyph plus a word, so it never relies on the glyph alone.
function Systems.relativeDirection(cameraYawDeg: number, targetBearingDeg: number): (string, string)
	local diff = ((targetBearingDeg - cameraYawDeg + 540) % 360) - 180
	local absDiff = math.abs(diff)
	if absDiff <= 22.5 then
		return "↑", "ahead"
	elseif absDiff >= 157.5 then
		return "↓", "behind you"
	elseif diff > 0 then
		return if absDiff <= 67.5 then "↗" else "→", "to your right"
	else
		return if absDiff <= 67.5 then "↖" else "←", "to your left"
	end
end

-- Roblox studs are roughly 0.28 m; show friendly metres, never raw studs.
function Systems.distanceText(studs: number): string
	if not isFiniteNumber(studs) or studs < 0 then
		return ""
	end
	local metres = studs * 0.28
	if metres < 10 then
		return string.format("%.0f m", metres)
	end
	return string.format("%.0f m", math.floor(metres / 5 + 0.5) * 5)
end

-- Onboarding -----------------------------------------------------------------
-- One gentle hint at a time, derived from real progress. Dismissible and
-- never a wall of text; it simply stops once the basics are done.

export type TutorialHint = { id: string, text: string }

function Systems.tutorialHint(stats: any, lighthouseStage: number, dismissed: boolean): TutorialHint?
	if dismissed or type(stats) ~= "table" then
		return nil
	end
	if (stats.gathered or 0) < 4 then
		return { id = "gather", text = "Walk to driftwood, stone or plants and hold the prompt to gather." }
	end
	if (stats.crafted or 0) < 1 then
		return { id = "craft", text = "Open Craft and turn driftwood into planks." }
	end
	if lighthouseStage < 1 then
		return { id = "restore", text = "Take 6 planks and 4 stone to the lighthouse door and restore its base." }
	end
	if (stats.built or 0) < 1 then
		return { id = "build", text = "Open Build and place something that makes the island yours." }
	end
	if (stats.visitsMade or 0) < 1 then
		return { id = "sail", text = "The dock route is open. Open Sail to visit Verdant Reach or a friend." }
	end
	return nil
end

-- Ethical daily goals --------------------------------------------------------
-- Deterministic per calendar date, small rewards, no streaks, no countdown
-- pressure, no punishment for skipping a day. They refresh; that is all.

export type DailyGoalDef = { id: string, title: string, kind: string, target: number, reward: { [string]: number } }

local function hashString(text: string): number
	local hash = 5381
	for index = 1, #text do
		hash = (hash * 33 + string.byte(text, index)) % 2147483647
	end
	return hash
end
Systems.hashString = hashString

function Systems.dailyGoals(dateKey: string, pool: { DailyGoalDef }, count: number?): { DailyGoalDef }
	local wanted = math.min(count or 3, #pool)
	local picked: { DailyGoalDef } = {}
	local used: { [number]: boolean } = {}
	local seed = hashString(dateKey)
	local guard = 0
	while #picked < wanted and guard < 200 do
		guard += 1
		seed = (seed * 33 + guard * 2654435761 % 2147483647) % 2147483647
		local index = (seed % #pool) + 1
		if not used[index] then
			used[index] = true
			table.insert(picked, pool[index])
		end
	end
	return picked
end

function Systems.dailyProgress(currentValue: number, baselineValue: number): number
	return math.max(0, (currentValue or 0) - (baselineValue or 0))
end

-- Crafting helpers -----------------------------------------------------------

function Systems.missingMaterials(
	inventory: { [string]: number },
	cost: { [string]: number },
	itemOrder: { string }
): { { itemId: string, have: number, need: number, short: number } }
	local missing = {}
	for _, itemId in itemOrder do
		local need = cost[itemId]
		if need then
			local have = inventory[itemId] or 0
			if have < need then
				table.insert(missing, { itemId = itemId, have = have, need = need, short = need - have })
			end
		end
	end
	return missing
end

function Systems.maxCraftable(
	inventory: { [string]: number },
	cost: { [string]: number },
	outputItemId: string,
	outputAmount: number,
	maxStack: number,
	batchCap: number
): number
	local limit = batchCap
	for itemId, amount in cost do
		if amount <= 0 then
			return 0
		end
		limit = math.min(limit, math.floor((inventory[itemId] or 0) / amount))
	end
	local room = math.max(0, maxStack - (inventory[outputItemId] or 0))
	limit = math.min(limit, math.floor(room / math.max(1, outputAmount)))
	return math.max(0, limit)
end

-- Fishing --------------------------------------------------------------------
-- Pity rule: after 3 misses in a row the next cast always catches, so a
-- quiet session never feels broken. Shells are a small keepsake chance.

function Systems.fishOutcome(roll: number, consecutiveMisses: number): string
	if consecutiveMisses >= 3 then
		return "fish"
	end
	if roll < 0.62 then
		return "fish"
	elseif roll < 0.72 then
		return "shell"
	end
	return "miss"
end

-- Building QoL ---------------------------------------------------------------

function Systems.nextRotation(rotation: number): number
	return (rotation + 90) % 360
end

function Systems.undoWindowOpen(placedAt: number, now: number, windowSeconds: number): boolean
	return isFiniteNumber(placedAt) and isFiniteNumber(now) and now >= placedAt and now - placedAt <= windowSeconds
end

-- Movement sanity (anti-exploit, server side) --------------------------------
-- Generous slack: this catches teleport hacks, not laggy honest players.

function Systems.movementPlausible(distance: number, elapsedSeconds: number, maxSpeed: number, slack: number): boolean
	if not isFiniteNumber(distance) or not isFiniteNumber(elapsedSeconds) or elapsedSeconds <= 0 then
		return true -- no evidence, no punishment
	end
	return distance <= maxSpeed * elapsedSeconds + slack
end

-- Island sign ----------------------------------------------------------------
-- Length/whitespace/control-character cleanup. The server still runs the
-- result through TextService filtering before anyone else sees it.

function Systems.sanitizeSign(text: any, maxLength: number?): string
	if type(text) ~= "string" then
		return ""
	end
	local cleaned = string.gsub(text, "[%z\1-\31\127]", " ")
	cleaned = string.gsub(cleaned, "%s+", " ")
	cleaned = string.gsub(cleaned, "^%s+", "")
	cleaned = string.gsub(cleaned, "%s+$", "")
	local limit = maxLength or 48
	if #cleaned > limit then
		cleaned = string.sub(cleaned, 1, limit)
		cleaned = string.gsub(cleaned, "%s+$", "")
	end
	return cleaned
end

-- Stats / journal ------------------------------------------------------------

function Systems.completionPercent(found: number, total: number): number
	if total <= 0 then
		return 100
	end
	return math.floor(math.clamp(found / total, 0, 1) * 100 + 0.5)
end

function Systems.formatPlaytime(totalSeconds: number): string
	local seconds = math.max(0, math.floor(totalSeconds or 0))
	local hours = math.floor(seconds / 3600)
	local minutes = math.floor((seconds % 3600) / 60)
	if hours > 0 then
		return string.format("%dh %02dm", hours, minutes)
	end
	if minutes > 0 then
		return string.format("%dm", minutes)
	end
	return "under a minute"
end

function Systems.welcomeBack(lastSeen: number, now: number): string?
	if not isFiniteNumber(lastSeen) or lastSeen <= 0 or not isFiniteNumber(now) then
		return nil
	end
	local days = math.floor((now - lastSeen) / 86400)
	if days < 1 then
		return nil
	end
	if days == 1 then
		return "Welcome back, wayfarer. Your island kept the light on."
	end
	return string.format("Welcome back, wayfarer. It has been %d days; your island kept the light on.", days)
end

-- State push diffing ---------------------------------------------------------
-- Cheap deterministic fingerprint so unchanged state is not re-sent.

local function fingerprintValue(value: any, depth: number): string
	local kind = type(value)
	if kind == "table" then
		if depth > 4 then
			return "{...}"
		end
		local keys = {}
		for key in value do
			table.insert(keys, tostring(key))
		end
		table.sort(keys)
		local parts = {}
		for _, key in keys do
			-- keys were stringified; recover the original key type for lookup
			local original: any = key
			if value[original] == nil and tonumber(key) ~= nil then
				original = tonumber(key)
			end
			table.insert(parts, key .. "=" .. fingerprintValue(value[original], depth + 1))
		end
		return "{" .. table.concat(parts, ",") .. "}"
	elseif kind == "string" then
		return string.format("%q", value)
	else
		return tostring(value)
	end
end

function Systems.stateFingerprint(state: any): string
	return fingerprintValue(state, 0)
end

-- Friendly error text --------------------------------------------------------
-- Server codes stay stable for logic; players read plain language.

local ERROR_TEXT: { [string]: string } = {
	rate_limited = "Slow down a moment, wayfarer.",
	invalid_recipe = "That recipe does not exist.",
	unknown_recipe = "That recipe does not exist.",
	bag_full = "Your bag is full. Make some room first.",
	missing_materials = "You are missing some materials.",
	unknown_structure = "That structure does not exist.",
	invalid_position = "That spot is not valid.",
	invalid_rotation = "That rotation is not valid.",
	placement_limit = "Your island is full of structures. Remove one to build more.",
	out_of_bounds = "That is outside your building area.",
	reserved_area = "Keep that area clear for the lighthouse, dock and spawn.",
	overlap = "Something is already built there.",
	too_far = "Move closer and try again.",
	not_found = "That structure is no longer there.",
	not_allowed = "The island owner has not enabled guest help.",
	complete = "The lighthouse already shines.",
	invalid_permissions = "Those settings could not be saved.",
	invalid_target = "That wayfarer could not be found.",
	not_in_server = "That wayfarer is not in this server.",
	visits_closed = "That island is not receiving visitors right now.",
	blocked = "You cannot sail there right now.",
	locked = "Restore the lighthouse base first. Then the route opens.",
	no_character = "Wait for your character to arrive, then try again.",
	no_session = "Your island is still loading. Try again in a moment.",
	unknown_mission = "That mission does not exist.",
	already_claimed = "Already claimed. Nicely done.",
	incomplete = "Not quite there yet. Keep going at your own pace.",
	unknown_cosmetic = "That style does not exist.",
	not_owned = "You do not own that yet.",
	invalid_id = "That could not be found.",
	nothing_to_undo = "Nothing recent to undo.",
	undo_expired = "Too late to undo that build; remove it for half the materials back.",
	invalid_settings = "Those settings could not be saved.",
	invalid_sign = "Your island sign could not be saved.",
	unknown_goal = "That goal is not one of today's gentle goals.",
	invalid_quantity = "Choose how many to craft first.",
}

function Systems.friendlyError(code: any): string
	if type(code) == "string" and ERROR_TEXT[code] then
		return ERROR_TEXT[code]
	end
	return "Something went wrong. Try again."
end

return Systems
