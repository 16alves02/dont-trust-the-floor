--!nonstrict
-- Persistence with session locking on DataStoreService.
-- Rules: a failed load never overwrites stored data; a profile locked by
-- another live session is played read-only (temporary) instead of stolen;
-- saves only happen while this session holds the lock.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local DataService = {}
DataService.__index = DataService

function DataService.new(storeName, staleSeconds, sanitize, defaultProfile)
	local self = setmetatable({}, DataService)
	self.store = DataStoreService:GetDataStore(storeName)
	self.staleSeconds = staleSeconds
	self.sanitize = sanitize
	self.defaultProfile = defaultProfile
	self.sessionId = HttpService:GenerateGUID(false)
	return self
end

local function keyFor(player)
	return "player_" .. tostring(player.UserId)
end

-- Returns session { profile, canSave, reason }.
function DataService:load(player)
	local key = keyFor(player)
	local capturedProfile = nil
	local lockedByOther = false

	for attempt = 1, 3 do
		lockedByOther = false
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(stored)
				local now = os.time()
				if type(stored) == "table" and type(stored.lock) == "table" then
					local lockAt = stored.lock.at
					if
						stored.lock.id ~= self.sessionId
						and type(lockAt) == "number"
						and now - lockAt < self.staleSeconds
					then
						lockedByOther = true
						return nil -- abort: do not touch another session's data
					end
				end
				local rawProfile = if type(stored) == "table" then stored.profile else nil
				capturedProfile = self.sanitize(rawProfile)
				return {
					profile = capturedProfile,
					lock = { id = self.sessionId, at = now },
					savedAt = now,
				}
			end)
		end)
		if ok and not lockedByOther and capturedProfile then
			return { profile = capturedProfile, canSave = true, reason = "loaded" }
		end
		if lockedByOther then
			return {
				profile = self.defaultProfile(),
				canSave = false,
				reason = "locked_by_other_session",
			}
		end
		if attempt < 3 then
			task.wait(attempt * 1.5)
		else
			warn("[WAYFARER] DataStore load failed for", player.Name, tostring(err))
		end
	end

	-- Studio without API access, or a DataStore outage: play with a
	-- temporary profile and never write, so stored data stays intact.
	return { profile = self.defaultProfile(), canSave = false, reason = "load_failed" }
end

function DataService:save(player, session, releaseLock)
	if not session.canSave then
		return false
	end
	local key = keyFor(player)
	local saved = false
	for attempt = 1, 3 do
		local ok, err = pcall(function()
			self.store:UpdateAsync(key, function(stored)
				local now = os.time()
				if type(stored) == "table" and type(stored.lock) == "table" then
					local lockAt = stored.lock.at
					if
						stored.lock.id ~= self.sessionId
						and type(lockAt) == "number"
						and now - lockAt < self.staleSeconds
					then
						return nil -- another session took over; do not overwrite
					end
				end
				saved = true
				return {
					profile = session.profile,
					lock = if releaseLock then nil else { id = self.sessionId, at = now },
					savedAt = now,
				}
			end)
		end)
		if ok and saved then
			return true
		end
		saved = false
		if attempt < 3 then
			task.wait(attempt)
		else
			warn("[WAYFARER] DataStore save failed for", player.Name, tostring(err))
		end
	end
	return false
end

return DataService
