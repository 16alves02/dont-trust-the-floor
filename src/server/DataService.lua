--!strict
local Players = game:GetService("Players")
local DataStoreService = game:GetService("DataStoreService")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local IS_STUDIO = RunService:IsStudio()
local Store: any = nil

-- O Studio usa perfis temporários em memória. Não tenta sequer obter o DataStore,
-- porque isso exige uma experiência publicada e acesso de API ativado.
if not IS_STUDIO then
    Store = DataStoreService:GetDataStore(Config.DataStoreName)
else
    warn("[Data] Studio test mode: profiles are temporary and will not be saved.")
end

local Data = {}

local profiles = {}
local dirtyVersion = {}
local loadedSuccessfully = {}
local saving = {}
local pendingWrites = {}
local pendingSaving = {}

local function finiteInteger(value, fallback)
    local number = tonumber(value)
    if not number or number ~= number or number == math.huge or number == -math.huge then
        return fallback
    end
    return math.max(0, math.floor(number))
end

local function clean(raw)
    local profile = { Coins = 0, Wins = 0, Owned = {}, Equipped = "" }
    if type(raw) == "table" then
        profile.Coins = finiteInteger(raw.Coins, 0)
        profile.Wins = finiteInteger(raw.Wins, 0)

        if type(raw.Owned) == "table" then
            for _, item in ipairs(Config.Shop) do
                if raw.Owned[item.Id] == true then profile.Owned[item.Id] = true end
            end
        end

        if type(raw.Equipped) == "string" and profile.Owned[raw.Equipped] then
            profile.Equipped = raw.Equipped
        end
    end
    return profile
end

local function markDirty(player)
    dirtyVersion[player] = (dirtyVersion[player] or 0) + 1
end

function Data.Load(player: Player)
    if player.Parent ~= Players then return nil end

    if IS_STUDIO then
        profiles[player] = clean(nil)
        loadedSuccessfully[player] = true
        dirtyVersion[player] = 0
        player:SetAttribute("DataLoadFailed", false)
        return profiles[player]
    end

    local userId = player.UserId
    while pendingSaving[userId] do task.wait(0.1) end

    local pending = pendingWrites[userId]
    if pending then
        pendingSaving[userId] = true
        local persisted = false
        for attempt = 1, 3 do
            local ok, err = pcall(function()
                Store:UpdateAsync("p_" .. userId, function()
                    return pending
                end)
            end)
            if ok then
                persisted = true
                break
            end
            warn("[Data] Pending profile recovery failed", userId, attempt, err)
            task.wait(attempt)
        end
        pendingSaving[userId] = nil

        if persisted and pendingWrites[userId] == pending then
            pendingWrites[userId] = nil
            if player.Parent ~= Players then return nil end
            profiles[player] = clean(pending)
            loadedSuccessfully[player] = true
            dirtyVersion[player] = 0
            player:SetAttribute("DataLoadFailed", false)
            return profiles[player]
        elseif not persisted then
            if player.Parent ~= Players then return nil end
            profiles[player] = clean(pending)
            loadedSuccessfully[player] = true
            dirtyVersion[player] = 1
            pendingWrites[userId] = nil
            player:SetAttribute("DataLoadFailed", false)
            warn("[Data] Reusing trusted pending snapshot while retrying persistence", userId)
            return profiles[player]
        end
    end

    local ok, result
    for attempt = 1, 4 do
        ok, result = pcall(function()
            return Store:GetAsync("p_" .. player.UserId)
        end)
        if ok then break end
        if player.Parent ~= Players then return nil end
        task.wait(attempt * 1.5)
    end

    if player.Parent ~= Players then return nil end

    profiles[player] = ok and clean(result) or clean(nil)
    loadedSuccessfully[player] = ok == true
    dirtyVersion[player] = 0

    if not ok then
        player:SetAttribute("DataLoadFailed", true)
        warn("[Data] Load failed; writes disabled to prevent overwriting existing data", player.UserId, result)
    else
        player:SetAttribute("DataLoadFailed", false)
    end
    return profiles[player]
end

function Data.Get(player: Player)
    return profiles[player]
end

function Data.IsLoaded(player: Player): boolean
    return profiles[player] ~= nil and loadedSuccessfully[player] == true
end

function Data.Public(player: Player)
    local profile = profiles[player]
    if not profile then return nil end

    local ownedCopy = {}
    for id, value in pairs(profile.Owned) do
        if value == true then ownedCopy[id] = true end
    end

    return {
        Coins = profile.Coins,
        Wins = profile.Wins,
        Owned = ownedCopy,
        Equipped = profile.Equipped,
        Shop = Config.Shop,
    }
end

function Data.AddCoins(player: Player, amount: number)
    local profile = profiles[player]
    if not profile or not loadedSuccessfully[player] then return false end
    if type(amount) ~= "number" or amount < 0 or amount ~= amount or amount == math.huge or amount == -math.huge then return false end

    profile.Coins = math.max(0, profile.Coins + math.floor(amount))
    markDirty(player)
    return true
end

function Data.AddWin(player: Player)
    local profile = profiles[player]
    if not profile or not loadedSuccessfully[player] then return false end
    profile.Wins += 1
    markDirty(player)
    return true
end

function Data.Buy(player: Player, id: string)
    if type(id) ~= "string" or #id > 40 then return false, "Item inválido." end
    local profile = profiles[player]
    if not profile or not loadedSuccessfully[player] then return false, "Dados indisponíveis." end

    local item
    for _, candidate in ipairs(Config.Shop) do
        if candidate.Id == id then item = candidate break end
    end
    if not item then return false, "Item inválido." end

    if profile.Owned[id] then
        profile.Equipped = id
    else
        if profile.Coins < item.Price then return false, "Moedas insuficientes." end
        profile.Coins -= item.Price
        profile.Owned[id] = true
        profile.Equipped = id
    end

    markDirty(player)
    return true, item.Name
end

local function writeSnapshot(userId: number, snapshot, attempts: number): boolean
    for attempt = 1, attempts do
        local ok, err = pcall(function()
            Store:UpdateAsync("p_" .. userId, function()
                return snapshot
            end)
        end)
        if ok then return true end

        warn("[Data] Snapshot write failed", userId, attempt, err)
        if attempt < attempts then task.wait(math.min(attempt * 2, 6)) end
    end
    return false
end

function Data.Save(player: Player): boolean
    if IS_STUDIO then
        -- O progresso funciona durante a sessão, mas nunca é persistido no Studio.
        return profiles[player] ~= nil
    end

    local profile = profiles[player]
    if not profile or not dirtyVersion[player] or dirtyVersion[player] == 0 then return true end
    if not loadedSuccessfully[player] then
        warn("[Data] Save blocked because load did not succeed", player.UserId)
        return false
    end
    if saving[player] then return false end

    saving[player] = true
    local version = dirtyVersion[player]
    local snapshot = clean(profile)
    local success = writeSnapshot(player.UserId, snapshot, 5)

    if success and dirtyVersion[player] == version then
        dirtyVersion[player] = 0
    end
    saving[player] = nil

    if not success then
        warn("[Data] Save exhausted retries; dirty profile retained in memory", player.UserId)
    end
    return success
end

function Data.FlushPending()
    if IS_STUDIO then return end

    for userId, snapshot in pairs(pendingWrites) do
        local hasActiveProfile = false
        for player in pairs(profiles) do
            if player.UserId == userId then
                hasActiveProfile = true
                break
            end
        end

        if not hasActiveProfile and not pendingSaving[userId] then
            pendingSaving[userId] = true
            local saved = writeSnapshot(userId, snapshot, 2)
            if saved and pendingWrites[userId] == snapshot then
                pendingWrites[userId] = nil
            end
            pendingSaving[userId] = nil
        end
    end
end

function Data.Release(player: Player)
    while saving[player] do task.wait(0.1) end
    local snapshot = profiles[player] and clean(profiles[player]) or nil
    local saved = Data.Save(player)
    if not saved and snapshot and loadedSuccessfully[player] then
        pendingWrites[player.UserId] = snapshot
        warn("[Data] Queued an in-memory retry for a profile that could not be saved", player.UserId)
    end
    profiles[player] = nil
    dirtyVersion[player] = nil
    loadedSuccessfully[player] = nil
    saving[player] = nil
end

return Data
