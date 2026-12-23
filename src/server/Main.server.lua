--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MarketplaceService = game:GetService("MarketplaceService")

local Config = require(ReplicatedStorage.Shared.Config)
local RoundManager = require(script.Parent.RoundManager)
local EventService = require(script.Parent.EventService)
local Data = require(script.Parent.DataService)
local Arena = require(script.Parent.ArenaService)
local Economy = require(script.Parent.EconomyService)
local PlayerLifecycle = require(script.Parent.PlayerLifecycle)

local remotes = ReplicatedStorage:FindFirstChild("DTF_Remotes") or Instance.new("Folder")
remotes.Name = "DTF_Remotes"
remotes.Parent = ReplicatedStorage

local function getRemote(name: string): RemoteEvent
    local remote = remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    remote.Name = name
    remote.Parent = remotes
    return remote :: RemoteEvent
end

local State = getRemote("State")
local Notify = getRemote("Notify")
local DataEvent = getRemote("Data")
local RequestData = getRemote("RequestData")
local Buy = getRemote("Buy")
local UseEmote = getRemote("UseEmote")
local SkipStageRequest = getRemote("SkipStageRequest")

local participants: {[Player]: boolean} = {}
local alive: {[Player]: boolean} = {}
local finished: {[Player]: boolean} = {}
local progress: {[Player]: number} = {}
local checkpoints: {[Player]: Vector3} = {}
local finishOrder: {Player} = {}
local skipUsed: {[Player]: boolean} = {}
local winner: Player? = nil
local roundFinishing = false
local lastHitAt: {[Player]: number} = {}
local pendingSkip: {[number]: number} = {}

local function notify(player: Player, message: string)
    if player.Parent == Players then Notify:FireClient(player, message) end
end

local function notifyAll(message: string)
    Notify:FireAllClients(message)
end

local function updateLeaderstats(player: Player, profile: any)
    local leaderstats = player:FindFirstChild("leaderstats")
    if not leaderstats then
        leaderstats = Instance.new("Folder")
        leaderstats.Name = "leaderstats"
        leaderstats.Parent = player
    end

    local wins = leaderstats:FindFirstChild("Vitórias") :: IntValue?
    if not wins then
        wins = Instance.new("IntValue")
        wins.Name = "Vitórias"
        wins.Parent = leaderstats
    end
    local coins = leaderstats:FindFirstChild("Moedas") :: IntValue?
    if not coins then
        coins = Instance.new("IntValue")
        coins.Name = "Moedas"
        coins.Parent = leaderstats
    end

    wins.Value = profile.Wins or 0
    coins.Value = profile.Coins or 0
end

local function sync(player: Player)
    local profile = Data.Public(player)
    if not profile then return end
    updateLeaderstats(player, profile)
    DataEvent:FireClient(player, profile)
end

local function alivePlayers(): {Player}
    local result = {}
    for player, active in pairs(alive) do
        if active and player.Parent == Players then table.insert(result, player) end
    end
    return result
end

local function participantList(): {Player}
    local result = {}
    for player, active in pairs(participants) do
        if active and player.Parent == Players then table.insert(result, player) end
    end
    return result
end

local function publish(phase: string, timeLeft: number, extra: string?)
    State:FireAllClients({
        Phase = phase,
        Time = timeLeft,
        Round = RoundManager.GetRoundId(),
        Players = #Players:GetPlayers(),
        Alive = #alivePlayers(),
        Finished = #finishOrder,
        Extra = extra or "",
    })
end

local function transition(nextState: string, phase: string, timeLeft: number, extra: string?)
    RoundManager.Transition(nextState, timeLeft, extra)
    publish(phase, timeLeft, extra)
end

local function applyCosmetic(player: Player)
    local profile = Data.Get(player)
    local character = player.Character
    if not profile or not character then return end

    for _, object in ipairs(character:GetDescendants()) do
        if object:GetAttribute("DTFCosmetic") then object:Destroy() end
    end

    local item
    for _, candidate in ipairs(Config.Shop) do
        if candidate.Id == profile.Equipped and profile.Owned[candidate.Id] then
            item = candidate
            break
        end
    end

    local isVip = player:GetAttribute("DTF_VIP") == true
    player:SetAttribute("DTF_Title", item and item.Type == "Title" and item.Name or (isVip and "VIP" or ""))
    if not item and not isVip then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    if item and item.Type == "Trail" and root then
        local a = Instance.new("Attachment")
        a.Position = Vector3.new(0, 0.8, 0)
        a:SetAttribute("DTFCosmetic", true)
        a.Parent = root
        local b = Instance.new("Attachment")
        b.Position = Vector3.new(0, -0.8, 0)
        b:SetAttribute("DTFCosmetic", true)
        b.Parent = root
        local trail = Instance.new("Trail")
        trail:SetAttribute("DTFCosmetic", true)
        trail.Attachment0 = a
        trail.Attachment1 = b
        trail.Lifetime = 0.45
        trail.Color = ColorSequence.new(item.Color)
        trail.Parent = root
    elseif item and item.Type == "Aura" then
        local highlight = Instance.new("Highlight")
        highlight:SetAttribute("DTFCosmetic", true)
        highlight.FillColor = item.Color
        highlight.OutlineColor = item.Color
        highlight.FillTransparency = 0.72
        highlight.Parent = character
    elseif item and item.Type == "Title" then
        local head = character:FindFirstChild("Head")
        if head then
            local gui = Instance.new("BillboardGui")
            gui:SetAttribute("DTFCosmetic", true)
            gui.Size = UDim2.fromOffset(130, 28)
            gui.StudsOffset = Vector3.new(0, 2.7, 0)
            gui.AlwaysOnTop = true
            gui.Parent = head
            local label = Instance.new("TextLabel")
            label.BackgroundTransparency = 1
            label.Size = UDim2.fromScale(1, 1)
            label.Text = item and item.Type == "Title" and item.Name or "✦ VIP ✦"
            label.TextColor3 = item and item.Type == "Title" and item.Color or Color3.fromRGB(255, 205, 55)
            label.TextStrokeTransparency = 0.2
            label.Font = Enum.Font.GothamBlack
            label.TextScaled = true
            label.Parent = gui
        end
    end

    if isVip and not (item and item.Type == "Title") then
        local head = character:FindFirstChild("Head")
        if head then
            local gui = Instance.new("BillboardGui")
            gui:SetAttribute("DTFCosmetic", true)
            gui.Size = UDim2.fromOffset(110, 26)
            gui.StudsOffset = Vector3.new(0, 2.7, 0)
            gui.AlwaysOnTop = true
            gui.Parent = head
            local label = Instance.new("TextLabel")
            label.BackgroundTransparency = 1
            label.Size = UDim2.fromScale(1, 1)
            label.Text = "✦ VIP ✦"
            label.TextColor3 = Color3.fromRGB(255, 205, 55)
            label.TextStrokeTransparency = 0.2
            label.Font = Enum.Font.GothamBlack
            label.TextScaled = true
            label.Parent = gui
        end
    end
end

Economy.Init(Data, Config, {notify = notify, notifyAll = notifyAll, sync = sync, applyCosmetic = applyCosmetic})

local function buildLobby()
    -- Remove o Baseplate e o SpawnLocation do template: caso contrário,
    -- o chão do template impede quedas para o plano de recuperação da torre.
    local templateBaseplate = workspace:FindFirstChild("Baseplate")
    if templateBaseplate and templateBaseplate:IsA("BasePart") then templateBaseplate:Destroy() end
    local templateSpawn = workspace:FindFirstChild("SpawnLocation")
    if templateSpawn and templateSpawn:IsA("SpawnLocation") then templateSpawn:Destroy() end

    local lobby = workspace:FindFirstChild("DTF_Lobby") or Instance.new("Folder")
    lobby.Name = "DTF_Lobby"
    lobby.Parent = workspace

    if not lobby:FindFirstChild("Platform") then
        local platform = Instance.new("Part")
        platform.Name = "Platform"
        platform.Size = Vector3.new(110, 2, 80)
        platform.Position = Vector3.new(0, 0, Config.LobbyOrigin.Z)
        platform.Anchored = true
        platform.Material = Enum.Material.Slate
        platform.Color = Color3.fromRGB(34, 37, 58)
        platform.Parent = lobby
    end

    -- SpawnLocation diretamente no Workspace para garantir o reconhecimento pelo sistema de spawn.
    local spawn = workspace:FindFirstChild("DTF_LobbySpawn") :: SpawnLocation?
    if not spawn then
        spawn = Instance.new("SpawnLocation")
        spawn.Name = "DTF_LobbySpawn"
        spawn.Size = Vector3.new(8, 1, 8)
        spawn.Position = Config.LobbyOrigin
        spawn.Anchored = true
        spawn.Neutral = true
        spawn.Transparency = 1
        spawn.Parent = workspace
    end

    if not lobby:FindFirstChild("LobbySign") then
        local sign = Instance.new("Part")
        sign.Name = "LobbySign"
        sign.Size = Vector3.new(34, 8, 1)
        sign.Position = Config.LobbyOrigin + Vector3.new(0, 10, 22)
        sign.Anchored = true
        sign.Color = Color3.fromRGB(24, 28, 48)
        sign.Parent = lobby

        local surface = Instance.new("SurfaceGui")
        surface.Face = Enum.NormalId.Front
        surface.Parent = sign
        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Size = UDim2.fromScale(1, 1)
        label.Text = "DON'T TRUST YOUR FRIEND\n4–8 JOGADORES • 6 FASES"
        label.TextColor3 = Color3.new(1, 1, 1)
        label.Font = Enum.Font.GothamBlack
        label.TextScaled = true
        label.Parent = surface
    end
end

local function teleportTo(player: Player, position: Vector3)
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not character or not root or not humanoid or humanoid.Health <= 0 then return false end
    character:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero
    return true
end

local function onHit(player: Player, message: string, forceCheckpoint: boolean?)
    if not RoundManager.IsActive() or not alive[player] then return end
    local now = os.clock()
    if lastHitAt[player] and now - lastHitAt[player] < 1 then return end
    local destination = checkpoints[player] or Config.CourseStart
    if teleportTo(player, destination) then
        lastHitAt[player] = now
        notify(player, message)
        notifyAll("[SFX:Fall] " .. player.DisplayName .. " foi apanhado por um obstáculo!")
    end
end

local function onCheckpoint(player: Player, checkpointIndex: number, position: Vector3)
    if not RoundManager.IsActive() or not alive[player] then return end
    if checkpointIndex > (progress[player] or 0) then
        progress[player] = checkpointIndex
        checkpoints[player] = position
        player:SetAttribute("DTF_Progress", checkpointIndex)
        notify(player, "CHECKPOINT ATIVADO! Já não voltas ao início.")
    end
end

local function onFinish(player: Player)
    if not RoundManager.IsActive() or not alive[player] or finished[player] then return end
    alive[player] = nil
    finished[player] = true
    table.insert(finishOrder, player)
    if not winner then
        winner = player
        notifyAll("[SFX:Victory] " .. player.DisplayName .. " chegou primeiro! 1.º LUGAR!")
    else
        notifyAll(player.DisplayName .. " terminou a corrida em " .. tostring(#finishOrder) .. ".º lugar!")
    end
    publish("CHEGADA", 0, player.DisplayName .. " terminou a torre!")
end

PlayerLifecycle.Init({
    config = {LobbyOrigin = Config.LobbyOrigin},
    data = Data,
    sync = sync,
    applyCosmetic = applyCosmetic,
    isParticipant = function(player) return participants[player] == true end,
    isAlive = function(player) return alive[player] == true end,
    eliminate = function(player, reason)
        if RoundManager.IsActive() then
            onHit(player, reason or "Foste atingido!", true)
        elseif RoundManager.GetState() == "Countdown" and participants[player] then
            teleportTo(player, Config.CourseStart)
        else
            teleportTo(player, Config.LobbyOrigin)
        end
    end,
    onRemoving = function(player)
        participants[player] = nil
        alive[player] = nil
        finished[player] = nil
        progress[player] = nil
        checkpoints[player] = nil
        skipUsed[player] = nil
        lastHitAt[player] = nil
        pendingSkip[player.UserId] = nil
        Economy.Release(player)
    end,
})

RequestData.OnServerEvent:Connect(function(player: Player)
    sync(player)
end)

Buy.OnServerEvent:Connect(function(player: Player, itemId: any)
    Economy.Purchase(player, itemId)
end)

UseEmote.OnServerEvent:Connect(function(player: Player)
    if participants[player] and alive[player] then
        notify(player, "Não podes usar emotes enquanto corres.")
        return
    end
    Economy.UseEmote(player)
end)

local function attachPlayer(player: Player)
    PlayerLifecycle.Attach(player)
    local passId = Config.VIPGamePassId or 0
    if passId > 0 then
        task.spawn(function()
            local ok, ownsPass = pcall(MarketplaceService.UserOwnsGamePassAsync, MarketplaceService, player.UserId, passId)
            if ok and player.Parent == Players then
                player:SetAttribute("DTF_VIP", ownsPass == true)
                applyCosmetic(player)
            elseif not ok then
                warn("[DTF] Não foi possível verificar o VIP para", player.UserId)
            end
        end)
    end
end

Players.PlayerAdded:Connect(attachPlayer)
Players.PlayerRemoving:Connect(PlayerLifecycle.Release)
for _, player in ipairs(Players:GetPlayers()) do attachPlayer(player) end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, gamePassId, wasPurchased)
    if wasPurchased and gamePassId == (Config.VIPGamePassId or 0) then
        player:SetAttribute("DTF_VIP", true)
        applyCosmetic(player)
    end
end)

buildLobby()

local function createPodium(placements: {Player})
    local names = {}
    for index = 1, math.min(3, #placements) do
        table.insert(names, tostring(index) .. ". " .. placements[index].DisplayName)
    end
    if #names == 0 then
        notifyAll("CORRIDA TERMINADA • Ninguém chegou ao portal.")
    else
        notifyAll("[SFX:Victory] PÓDIO\n" .. table.concat(names, "  |  "))
    end
end

local function buildPlacements(): {Player}
    local placements = {}
    local included: {[Player]: boolean} = {}
    for _, player in ipairs(finishOrder) do
        if player.Parent == Players then
            table.insert(placements, player)
            included[player] = true
        end
    end

    local remaining = {}
    for player in pairs(participants) do
        if player.Parent == Players and not included[player] then table.insert(remaining, player) end
    end
    table.sort(remaining, function(a, b)
        local aProgress = progress[a] or 0
        local bProgress = progress[b] or 0
        if aProgress == bProgress then
            local aZ = a.Character and a.Character:GetPivot().Position.Z or 0
            local bZ = b.Character and b.Character:GetPivot().Position.Z or 0
            return aZ > bZ
        end
        return aProgress > bProgress
    end)
    for _, player in ipairs(remaining) do table.insert(placements, player) end
    return placements
end

local function cleanupRound(token: number)
    roundFinishing = true
    local placements = buildPlacements()
    createPodium(placements)
    Economy.AwardPodium(token, placements, participantList(), finishOrder)
    for _, player in ipairs(Players:GetPlayers()) do sync(player) end

    transition("Results", "PÓDIO", Config.ResultsDuration, winner and ("Vencedor: " .. winner.DisplayName) or "Tempo esgotado")
    EventService.Cleanup()
    task.wait(Config.ResultsDuration)
    transition("Cleanup", "A LIMPAR", 0, "A preparar a próxima corrida")

    for _, player in ipairs(Players:GetPlayers()) do
        participants[player] = nil
        alive[player] = nil
        finished[player] = nil
        progress[player] = nil
        checkpoints[player] = nil
        skipUsed[player] = nil
        if not player.Character or not player.Character:FindFirstChildOfClass("Humanoid") or (player.Character:FindFirstChildOfClass("Humanoid") :: Humanoid).Health <= 0 then
            pcall(function() player:LoadCharacter() end)
        end
        task.spawn(function()
            task.wait(0.35)
            PlayerLifecycle.Teleport(player, Config.LobbyOrigin)
        end)
        Data.Save(player)
    end

    Arena.Destroy()
    Economy.ForgetRound(token)
    table.clear(finishOrder)
    winner = nil
    roundFinishing = false
    transition("Waiting", "À ESPERA", 0, "A próxima corrida começa em breve")
end

local function runRound()
    local token = RoundManager.BeginRound()
    EventService.Begin(token)
    table.clear(participants)
    table.clear(alive)
    table.clear(finished)
    table.clear(progress)
    table.clear(checkpoints)
    table.clear(finishOrder)
    table.clear(skipUsed)
    table.clear(lastHitAt)
    winner = nil
    roundFinishing = false

    local checkpointPart, finishPart = Arena.Build({
        isAlive = function(player) return RoundManager.IsActive() and alive[player] == true end,
        notify = notify,
        notifyAll = notifyAll,
        onHit = onHit,
        onCheckpoint = onCheckpoint,
        onFinish = onFinish,
    })
    if not checkpointPart or not finishPart then error("Arena.Build did not return checkpoint and finish parts") end

    local joined = Players:GetPlayers()
    table.sort(joined, function(a, b) return a.UserId < b.UserId end)
    local startPosition = Config.CourseStart
    for index, player in ipairs(joined) do
        if index > Config.MaxPlayers then break end
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            participants[player] = true
            alive[player] = true
            progress[player] = 0
            checkpoints[player] = startPosition
            skipUsed[player] = false
            pendingSkip[player.UserId] = nil
            player:SetAttribute("DTF_Progress", 0)
            local offset = Vector3.new(((index - 1) % 4) * 7 - 10.5, 0, math.floor((index - 1) / 4) * 7 - 3.5)
            if not PlayerLifecycle.Teleport(player, startPosition + offset) then
                participants[player] = nil
                alive[player] = nil
            end
        end
    end

    if #alivePlayers() < Config.MinPlayers then
        transition("Cleanup", "CORRIDA CANCELADA", 0, "São necessários pelo menos quatro jogadores.")
        EventService.Cleanup()
        Arena.Destroy()
        transition("Waiting", "À ESPERA", 0, "À espera de quatro jogadores")
        return
    end

    for seconds = 3, 1, -1 do
        publish("PREPARA-TE", seconds, "6 fases • 3 minutos • não confies em ninguém")
        task.wait(1)
    end

    transition("Active", "CORRIDA", Config.RoundDuration, "Chega ao portal e usa os botões de sabotagem!")
    for seconds = Config.RoundDuration, 1, -1 do
        if not RoundManager.IsActive() or #alivePlayers() == 0 then break end
        publish("CORRIDA", seconds, "Em prova: " .. tostring(#alivePlayers()) .. " • Chegadas: " .. tostring(#finishOrder))
        task.wait(1)
    end

    if not roundFinishing then cleanupRound(token) end
end

local function recoverRound(err: any)
    warn("[DTTF] Erro na corrida; a recuperar:", err)
    if RoundManager.GetState() ~= "Waiting" and RoundManager.GetState() ~= "Cleanup" then
        pcall(function() transition("Cleanup", "A RECUPERAR", 0, "A corrida foi terminada por segurança") end)
    end
    EventService.Cleanup()
    Arena.Destroy()
    for _, player in ipairs(Players:GetPlayers()) do
        participants[player] = nil
        alive[player] = nil
        task.spawn(function()
            task.wait(0.2)
            PlayerLifecycle.Teleport(player, Config.LobbyOrigin)
        end)
    end
    if RoundManager.GetState() == "Cleanup" then transition("Waiting", "À ESPERA", 0, "A ronda foi recuperada") end
end

SkipStageRequest.OnServerEvent:Connect(function(player: Player)
    local productId = Config.SkipStageProductId or 0
    if productId <= 0 then
        notify(player, "O produto Pular Fase ainda não está configurado.")
        return
    end
    if not RoundManager.IsActive() or not participants[player] or not alive[player] or skipUsed[player] then
        notify(player, "Pular Fase só pode ser usado uma vez durante uma corrida.")
        return
    end
    if pendingSkip[player.UserId] == RoundManager.GetRoundId() then
        notify(player, "Já tens um pedido de compra pendente.")
        return
    end
    pendingSkip[player.UserId] = RoundManager.GetRoundId()
    MarketplaceService:PromptProductPurchase(player, productId)
end)

MarketplaceService.ProcessReceipt = function(receiptInfo)
    if receiptInfo.ProductId ~= (Config.SkipStageProductId or 0) then
        return Enum.ProductPurchaseDecision.NotProcessedYet
    end
    local player = Players:GetPlayerByUserId(receiptInfo.PlayerId)
    if not player then return Enum.ProductPurchaseDecision.NotProcessedYet end
    local requestedRound = pendingSkip[player.UserId]
    pendingSkip[player.UserId] = nil
    if requestedRound == RoundManager.GetRoundId() and RoundManager.IsActive() and alive[player] and not skipUsed[player] then
        skipUsed[player] = true
        local current = player.Character and player.Character:GetPivot().Position or Config.CourseStart
        local targetZ = math.min(current.Z + 72, 548)
        teleportTo(player, Vector3.new(0, math.max(12, current.Y), targetZ))
        notify(player, "PULASTE UMA SECÇÃO! Não podes repetir nesta corrida.")
    end
    return Enum.ProductPurchaseDecision.PurchaseGranted
end

task.spawn(function()
    while true do
        while #Players:GetPlayers() < Config.MinPlayers do
            publish("À ESPERA", 0, "À espera de " .. tostring(Config.MinPlayers) .. " jogadores")
            task.wait(2)
        end

        transition("Intermission", "INTERVALO", Config.Intermission, "A corrida começa em breve")
        local cancelled = false
        for seconds = Config.Intermission, 1, -1 do
            if #Players:GetPlayers() < Config.MinPlayers then
                cancelled = true
                break
            end
            publish("INTERVALO", seconds, "Prepara-te para a torre!")
            task.wait(1)
        end

        if cancelled then
            transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
        elseif #Players:GetPlayers() >= Config.MinPlayers then
            transition("Countdown", "TELEPORTE", 3, "A preparar a torre")
            local ok, err = pcall(runRound)
            if not ok then recoverRound(err) end
        end
        task.wait(1)
    end
end)

task.spawn(function()
    while true do
        task.wait(60)
        for _, player in ipairs(Players:GetPlayers()) do Data.Save(player) end
        Data.FlushPending()
    end
end)

game:BindToClose(function()
    EventService.Cleanup()
    for _, player in ipairs(Players:GetPlayers()) do Data.Save(player) end
    Data.FlushPending()
    task.wait(2)
end)
