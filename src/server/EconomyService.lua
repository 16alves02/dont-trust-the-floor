--!strict
local EconomyService = {}

local Data: any = nil
local Config: any = nil
local callbacks: any = nil
local purchaseAt: {[Player]: number} = {}
local emoteAt: {[Player]: number} = {}
type AwardFlags = {Participation: boolean?, Podium: boolean?, Finish: boolean?}
local awardedRounds: {[number]: {[number]: AwardFlags}} = {}

function EconomyService.Init(dataService: any, config: any, handlers: any)
    Data = dataService
    Config = config
    callbacks = handlers
end

function EconomyService.Purchase(player: Player, itemId: any): boolean
    if not Data or type(itemId) ~= "string" or #itemId > 40 then return false end
    local now = os.clock()
    if purchaseAt[player] and now - purchaseAt[player] < 0.65 then return false end
    purchaseAt[player] = now

    local ok, result = Data.Buy(player, itemId)
    if ok then
        callbacks.applyCosmetic(player)
        callbacks.notify(player, tostring(result) .. " equipado!")
        callbacks.sync(player)
        task.spawn(Data.Save, player)
    else
        callbacks.notify(player, tostring(result))
    end
    return ok
end

function EconomyService.UseEmote(player: Player): boolean
    if not Data or not Data.IsLoaded(player) then return false end
    local now = os.clock()
    if emoteAt[player] and now - emoteAt[player] < 3 then return false end
    emoteAt[player] = now

    local profile = Data.Get(player)
    if not profile then return false end
    local item
    for _, candidate in ipairs(Config.Shop) do
        if candidate.Id == profile.Equipped and candidate.Type == "Emote" then
            item = candidate
            break
        end
    end
    if not item then
        callbacks.notify(player, "Equipa primeiro um emote na loja.")
        return false
    end

    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end

    local ok, played = pcall(function()
        return humanoid:PlayEmote(item.Emote)
    end)
    if not ok or played ~= true then
        callbacks.notify(player, item.Name .. "!")
    end
    return true
end

function EconomyService.AwardPodium(roundId: number, placements: {Player}, participants: {Player}, finishers: {Player})
    if not Data then return end
    local roundAwards = awardedRounds[roundId] or {}
    awardedRounds[roundId] = roundAwards

    local function flagsFor(player: Player): AwardFlags
        local flags = roundAwards[player.UserId]
        if not flags then
            flags = {}
            roundAwards[player.UserId] = flags
        end
        return flags
    end

    -- Toda a gente recebe participação; os três primeiros recebem prémios adicionais.
    for _, player in ipairs(participants) do
        if Data.IsLoaded(player) then
            local flags = flagsFor(player)
            if not flags.Participation then
                flags.Participation = true
                Data.AddCoins(player, Config.ParticipationReward)
            end
        end
    end

    for place = 1, math.min(3, #placements) do
        local player = placements[place]
        if Data.IsLoaded(player) then
            local flags = flagsFor(player)
            if not flags.Podium then
                flags.Podium = true
                Data.AddCoins(player, Config.PodiumRewards[place])
                if place == 1 then Data.AddWin(player) end
                callbacks.notify(player, place == 1
                    and ("1.º LUGAR! +" .. tostring(Config.PodiumRewards[place]) .. " moedas de pódio e uma vitória!")
                    or (tostring(place) .. ".º LUGAR! +" .. tostring(Config.PodiumRewards[place]) .. " moedas de pódio."))
            end
        end
    end

    for _, player in ipairs(finishers) do
        if Data.IsLoaded(player) then
            local flags = flagsFor(player)
            local isPodium = placements[1] == player or placements[2] == player or placements[3] == player
            if not isPodium and not flags.Finish then
                flags.Finish = true
                Data.AddCoins(player, Config.FinishReward)
                callbacks.notify(player, "Terminaste a corrida! +" .. tostring(Config.FinishReward) .. " moedas.")
            end
        end
    end

    for _, player in ipairs(participants) do
        callbacks.sync(player)
        task.spawn(Data.Save, player)
    end
end

function EconomyService.Release(player: Player)
    purchaseAt[player] = nil
    emoteAt[player] = nil
end

function EconomyService.ForgetRound(roundId: number)
    awardedRounds[roundId] = nil
end

return EconomyService
