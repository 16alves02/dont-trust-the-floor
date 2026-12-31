--!nonstrict
-- Persistence with per-player-session locking on DataStoreService.
-- Audit rules (2026-12-31):
--  * every player load gets its own lock token;
--  * a save writes only when the stored lock token matches exactly,
--    so a stale session can never overwrite newer data, even after
--    the newer session released its lock;
--  * corrupt or future-version records are never overwritten on load;
--    the player plays on a temporary profile instead;
--  * saves write a snapshot, not the live profile table;
--  * every save keeps the previous profile as an in-record backup, and a
--    corrupt primary falls back to that backup instead of losing the island.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local DataService = {}
DataService.__index = DataService

local SUPPORTED_VERSION = 3

function DataService.new(storeName, staleSeconds, sanitize, defaultProfile)
	local self = setmetatable({}, DataService)
	self.store = DataStoreService:GetDataStore(storeName)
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
	local key = keyFor(player)
	local token = HttpService:GenerateGUID(false)

	for attempt = 1, 3 do
		local capturedProfile = nil
		local outcome = nil
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(stored)
				local now = os.time()
				if stored ~= nil and (type(stored) ~= "table" or type(stored.profile) ~= "table") then
					local lockHeld = type(stored) == "table" and type(stored.lock) == "table"
						and type(stored.lock.at) == "number" and now - stored.lock.at < self.staleSeconds
					if not lockHeld and type(stored) == "table" and type(stored.backup) == "table"
						and not (type(stored.backup.version) == "number" and stored.backup.version > SUPPORTED_VERSION) then
						-- Primary is corrupt but the last good backup is intact:
						-- recover from it under a fresh lock, keep it as backup.
						capturedProfile = self.sanitize(stored.backup)
						outcome = "loaded_from_backup"
						return {
							profile = deepCopy(capturedProfile),
							backup = deepCopy(stored.backup),
							lock = { id = token, at = now },
							savedAt = now,
						}
					end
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
					backup = if type(stored) == "table" and type(stored.backup) == "table"
						then deepCopy(stored.backup) else nil,
					lock = { id = token, at = now },
					savedAt = now,
				}
			end)
		end)
		if ok and (outcome == "loaded" or outcome == "loaded_from_backup") and capturedProfile then
			if outcome == "loaded_from_backup" then
				warn("[WAYFARER] Recovered profile from backup for", player.Name)
			end
			return { profile = capturedProfile, canSave = true, reason = outcome, lockToken = token }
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
	if not session.canSave or not session.lockToken then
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
					backup = if type(stored.profile) == "table" then stored.profile else stored.backup,
					backupSavedAt = stored.savedAt,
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
