--!nonstrict
-- Persistence with per-player-session locking on DataStoreService.
-- Audit rules (2026-12-31):
--  * every player load gets its own lock token;
--  * a save writes only when the stored lock token matches exactly,
--    so a stale session can never overwrite newer data, even after
--    the newer session released its lock;
--  * corrupt or future-version records are never overwritten on load;
--    the player plays on a temporary profile instead;
--  * saves write a snapshot, not the live profile table.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local DataService = {}
DataService.__index = DataService

local SUPPORTED_VERSION = 2

function DataService.new(storeName, staleSeconds, sanitize, defaultProfile)
	local self = setmetatable({}, DataService)
	-- Unpublished Studio places cannot access DataStore; GetDataStore
	-- throws there and must never kill the server script.
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(storeName)
	end)
	self.store = if ok then store else nil
	if not ok then
		warn("[WAYFARER] DataStore unavailable (unpublished place?):", tostring(store))
	end
	self.staleSeconds = staleSeconds
	self.sanitize = sanitize
	self.defaultProfile = defaultProfile
	return self
end

local function keyFor(player)
	return "player_" .. tostring(player.UserId)
end

local function deepCopy(value)
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in pairs(value) do
		copy[k] = deepCopy(v)
	end
	return copy
end

-- Returns { profile, canSave, reason, lockToken }.
function DataService:load(player)
	if not self.store then
		return { profile = self.defaultProfile(), canSave = false, reason = "datastore_unavailable", lockToken = nil }
	end
	local key = keyFor(player)
	local token = HttpService:GenerateGUID(false)

	for attempt = 1, 3 do
		local capturedProfile = nil
		local outcome = nil
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(stored)
				local now = os.time()
				if stored ~= nil and (type(stored) ~= "table" or type(stored.profile) ~= "table") then
					outcome = "corrupt_record"
					return nil -- preserve the original for recovery
				end
				if type(stored) == "table" and type(stored.profile.version) == "number"
					and stored.profile.version > SUPPORTED_VERSION then
					outcome = "future_version"
					return nil -- never downgrade a newer build's data
				end
				if type(stored) == "table" and type(stored.lock) == "table" then
					local lockAt = stored.lock.at
					if type(lockAt) == "number" and now - lockAt < self.staleSeconds then
						outcome = "locked_by_other_session"
						return nil
					end
				end
				local rawProfile = if type(stored) == "table" then stored.profile else nil
				capturedProfile = self.sanitize(rawProfile)
				outcome = "loaded"
				return {
					profile = deepCopy(capturedProfile),
					lock = { id = token, at = now },
					savedAt = now,
				}
			end)
		end)
		if ok and outcome == "loaded" and capturedProfile then
			return { profile = capturedProfile, canSave = true, reason = "loaded", lockToken = token }
		end
		if ok and outcome ~= nil then
			warn("[WAYFARER] Profile not writable for", player.Name, outcome)
			return { profile = self.defaultProfile(), canSave = false, reason = outcome, lockToken = nil }
		end
		if attempt < 3 then
			task.wait(attempt * 1.5)
		else
			warn("[WAYFARER] DataStore load failed for", player.Name, tostring(err))
		end
	end

	return { profile = self.defaultProfile(), canSave = false, reason = "load_failed", lockToken = nil }
end

-- Returns saved (boolean), reason. Writes only under our exact lock.
function DataService:save(player, session, releaseLock)
	if not self.store or not session.canSave or not session.lockToken then
		return false, "read_only"
	end
	local key = keyFor(player)
	local snapshot = deepCopy(session.profile)
	for attempt = 1, 3 do
		local outcome = nil
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(stored)
				if type(stored) ~= "table" or type(stored.lock) ~= "table"
					or stored.lock.id ~= session.lockToken then
					outcome = "lock_lost"
					return nil -- stale session: never overwrite newer data
				end
				local now = os.time()
				outcome = "saved"
				return {
					profile = snapshot,
					lock = if releaseLock then nil else { id = session.lockToken, at = now },
					savedAt = now,
				}
			end)
		end)
		if ok and outcome == "saved" then
			return true, "saved"
		end
		if ok and outcome == "lock_lost" then
			warn("[WAYFARER] Lock lost for", player.Name, "session is now read-only")
			return false, "lock_lost"
		end
		if attempt < 3 then
			task.wait(attempt)
		else
			warn("[WAYFARER] DataStore save failed for", player.Name, tostring(err))
		end
	end
	return false, "datastore_error"
end

return DataService
