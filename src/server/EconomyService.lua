--!strict
local EconomyService = {}

local Data: any = nil
local Config: any = nil
local callbacks: any = nil
local purchaseAt = {}
local awardedRounds = {}

function EconomyService.Init(dataService: any, config: any, handlers: any)
    Data = dataService
    Config = config
    callbacks = handlers
end

function EconomyService.Purchase(player: Player, itemId: any)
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

function EconomyService.AwardRound(roundId: number, survivors: {Player})
    if not Data then return end
    local roundAwards = awardedRounds[roundId] or {}
    awardedRounds[roundId] = roundAwards

    local winner = #survivors == 1
    for _, player in ipairs(survivors) do
        if not roundAwards[player.UserId] and Data.IsLoaded(player) then
            roundAwards[player.UserId] = true
            Data.AddCoins(player, Config.SurvivalReward)
            if winner then
                Data.AddCoins(player, Config.WinnerReward)
                Data.AddWin(player)
            end
            callbacks.sync(player)
            callbacks.notify(player, winner and "VITÓRIA! Recebeste moedas extra." or "Sobreviveste! Recebeste moedas.")
            task.spawn(Data.Save, player)
        end
    end
end

function EconomyService.Release(player: Player)
    purchaseAt[player] = nil
end

function EconomyService.ForgetRound(roundId: number)
    awardedRounds[roundId] = nil
end

return EconomyService
