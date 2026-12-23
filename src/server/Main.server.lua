--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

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
local Buy = getRemote("Buy")

local participants: {[Player]: boolean} = {}
local alive: {[Player]: boolean} = {}
local finished: {[Player]: boolean} = {}
local progress: {[Player]: number} = {}
local trapCharges: {[Player]: number} = {}
local trapCooldowns: {[Player]: number} = {}
local lastEliminated: {[Player]: number} = {}
local winner: Player? = nil

local function notify(player: Player, message: string)
    if player.Parent == Players then Notify:FireClient(player, message) end
end

local function sync(player: Player)
    local profile = Data.Public(player)
    if profile then DataEvent:FireClient(player, profile) end
end

local function alivePlayers(): {Player}
    local result = {}
    for player, active in pairs(alive) do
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
        Finished = 0,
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
    if not item then return end

    local root = character:FindFirstChild("HumanoidRootPart")
    if item.Type == "Trail" and root then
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
    elseif item.Type == "Aura" then
        local highlight = Instance.new("Highlight")
        highlight:SetAttribute("DTFCosmetic", true)
        highlight.FillColor = item.Color
        highlight.OutlineColor = item.Color
        highlight.FillTransparency = 0.72
        highlight.Parent = character
    elseif item.Type == "Title" then
        local head = character:FindFirstChild("Head")
        if head then
            local gui = Instance.new("BillboardGui")
            gui:SetAttribute("DTFCosmetic", true)
            gui.Size = UDim2.fromOffset(110, 28)
            gui.StudsOffset = Vector3.new(0, 2.7, 0)
            gui.AlwaysOnTop = true
            gui.Parent = head
            local label = Instance.new("TextLabel")
            label.BackgroundTransparency = 1
            label.Size = UDim2.fromScale(1, 1)
            label.Text = "✦ PRO ✦"
            label.TextColor3 = item.Color
            label.TextStrokeTransparency = 0.2
            label.Font = Enum.Font.GothamBlack
            label.TextScaled = true
            label.Parent = gui
        end
    end
end

Economy.Init(Data, Config, { notify = notify, sync = sync, applyCosmetic = applyCosmetic })

local function buildLobby()
    local lobby = workspace:FindFirstChild("DTF_Lobby") or Instance.new("Folder")
    lobby.Name = "DTF_Lobby"
    lobby.Parent = workspace
    if lobby:FindFirstChild("Platform") then return end

    local platform = Instance.new("Part")
    platform.Name = "Platform"
    platform.Size = Vector3.new(100, 2, 70)
    platform.Position = Vector3.new(0, 0, Config.LobbyOrigin.Z)
    platform.Anchored = true
    platform.Material = Enum.Material.Slate
    platform.Color = Color3.fromRGB(34, 37, 58)
    platform.Parent = lobby

    local spawn = Instance.new("SpawnLocation")
    spawn.Name = "LobbySpawn"
    spawn.Size = Vector3.new(8, 1, 8)
    spawn.Position = Config.LobbyOrigin
    spawn.Anchored = true
    spawn.Neutral = true
    spawn.Transparency = 1
    spawn.Parent = lobby
end

local function eliminate(player: Player, reason: string, killCharacter: boolean?)
    if not RoundManager.IsActive() or not participants[player] or not alive[player] then return end
    local now = os.clock()
    if lastEliminated[player] and now - lastEliminated[player] < 0.3 then return end
    lastEliminated[player] = now
    alive[player] = nil
    if killCharacter ~= false then
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then humanoid.Health = 0 end
    end
    notify(player, reason)
    publish("ELIMINADO", 0, player.DisplayName .. " caiu!")
end

local function activateTrap(player: Player, position: Vector3)
    if not RoundManager.IsActive() or not participants[player] or not alive[player] then return end
    local now = os.clock()
    if (trapCooldowns[player] or 0) > now then
        notify(player, "A armadilha ainda está a recarregar.")
        return
    end
    if (trapCharges[player] or 0) <= 0 then
        notify(player, "Já usaste as tuas armadilhas nesta ronda.")
        return
    end

    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if not root or (root.Position - position).Magnitude > 14 then return end

    trapCharges[player] -= 1
    trapCooldowns[player] = now + Config.TrapCooldown
    notify(player, "ARMADILHA ATIVADA! Afasta-te do botão.")
    for _, target in ipairs(alivePlayers()) do
        if target ~= player then
            local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
            if targetRoot and (targetRoot.Position - position).Magnitude <= Config.TrapRadius then
                notify(target, "CUIDADO! Uma armadilha foi ativada perto de ti!")
            end
        end
    end

    task.delay(1.15, function()
        if not RoundManager.IsActive() then return end
        local pulse = Instance.new("Part")
        pulse.Name = "TrapPulse"
        pulse.Shape = Enum.PartType.Ball
        pulse.Size = Vector3.new(2, 2, 2)
        pulse.Position = position
        pulse.Anchored = true
        pulse.CanCollide = false
        pulse.Material = Enum.Material.Neon
        pulse.Color = Color3.fromRGB(255, 65, 85)
        pulse.Parent = workspace
        local tween = game:GetService("TweenService"):Create(pulse, TweenInfo.new(0.45), {
            Size = Vector3.new(Config.TrapRadius * 2, Config.TrapRadius * 2, Config.TrapRadius * 2),
            Transparency = 1,
        })
        tween:Play()
        game:GetService("Debris"):AddItem(pulse, 0.6)

        for _, target in ipairs(alivePlayers()) do
            if target ~= player then
                local targetRoot = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local delta = targetRoot.Position - position
                    if delta.Magnitude <= Config.TrapRadius then
                        local direction = delta.Magnitude > 0.1 and delta.Unit or Vector3.new(0, 1, 0)
                        targetRoot.AssemblyLinearVelocity = direction * Config.TrapImpulse + Vector3.new(0, 32, 0)
                    end
                end
            end
        end
    end)
    publish("SABOTAGEM", 0, player.DisplayName .. " ativou uma armadilha!")
end

local function onCheckpoint(player: Player, checkpointIndex: number)
    if not RoundManager.IsActive() or not alive[player] then return end
    if checkpointIndex > (progress[player] or 0) then
        progress[player] = checkpointIndex
        player:SetAttribute("DTF_Progress", checkpointIndex)
        notify(player, "CHECKPOINT! +" .. tostring(checkpointIndex) .. " progresso")
    end
end

local function onFinish(player: Player)
    if not RoundManager.IsActive() or not alive[player] then return end
    alive[player] = nil
    finished[player] = true
    if not winner then
        winner = player
        Economy.AwardRound(RoundManager.GetRoundId(), {player})
        notify(player, "VITÓRIA! Foste o primeiro a chegar ao fim.")
        for _, other in ipairs(Players:GetPlayers()) do
            if other ~= player then notify(other, player.DisplayName .. " chegou primeiro! Apanha-o!") end
        end
    else
        notify(player, "Conseguiste terminar o percurso!")
        if Data.IsLoaded(player) then
            Data.AddCoins(player, Config.SurvivalReward)
            sync(player)
        end
    end
    publish("CHEGADA", 0, player.DisplayName .. " terminou o percurso!")
end

PlayerLifecycle.Init({
    config = { LobbyOrigin = Config.LobbyOrigin },
    data = Data,
    sync = sync,
    applyCosmetic = applyCosmetic,
    isParticipant = function(player) return participants[player] == true end,
    isAlive = function(player) return alive[player] == true end,
    eliminate = function(player, reason, killCharacter) eliminate(player, reason or "Foste eliminado.", killCharacter) end,
    onRemoving = function(player)
        participants[player] = nil
        alive[player] = nil
        finished[player] = nil
        progress[player] = nil
        trapCharges[player] = nil
        trapCooldowns[player] = nil
        lastEliminated[player] = nil
        Economy.Release(player)
    end,
})

Buy.OnServerEvent:Connect(function(player: Player, itemId: any)
    Economy.Purchase(player, itemId)
end)

Players.PlayerAdded:Connect(PlayerLifecycle.Attach)
Players.PlayerRemoving:Connect(PlayerLifecycle.Release)
for _, player in ipairs(Players:GetPlayers()) do PlayerLifecycle.Attach(player) end

buildLobby()

local function cleanupRound(token: number)
    transition("Results", "FIM DA CORRIDA", 6, winner and ("Vencedor: " .. winner.DisplayName) or "Ninguém chegou ao fim")
    EventService.Cleanup()
    task.wait(6)
    transition("Cleanup", "A LIMPAR", 0, "A preparar a próxima corrida")
    for _, player in ipairs(Players:GetPlayers()) do
        participants[player] = nil
        alive[player] = nil
        finished[player] = nil
        progress[player] = nil
        trapCharges[player] = nil
        trapCooldowns[player] = nil
        if not player.Character or not player.Character:FindFirstChildOfClass("Humanoid") or (player.Character:FindFirstChildOfClass("Humanoid") :: Humanoid).Health <= 0 then
            pcall(function() player:LoadCharacter() end)
        end
        task.spawn(function()
            task.wait(0.3)
            PlayerLifecycle.Teleport(player, Config.LobbyOrigin)
        end)
        Data.Save(player)
    end
    Arena.Destroy()
    Economy.ForgetRound(token)
    winner = nil
    transition("Waiting", "À ESPERA", 0, "A próxima corrida começa em breve")
end

local function runRound()
    local token = RoundManager.BeginRound()
    EventService.Begin(token)
    table.clear(participants)
    table.clear(alive)
    table.clear(finished)
    table.clear(progress)
    table.clear(trapCharges)
    table.clear(trapCooldowns)
    table.clear(lastEliminated)
    winner = nil

    local checkpoints, finishPart, lava = Arena.Build(activateTrap)
    local joined = Players:GetPlayers()
    for index, player in ipairs(joined) do
        if index > Config.MaxPlayers then break end
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            participants[player] = true
            alive[player] = true
            trapCharges[player] = Config.TrapCharges
            progress[player] = 0
            player:SetAttribute("DTF_Progress", 0)
            local offset = Vector3.new(((index - 1) % 4) * 7 - 10.5, 0, math.floor((index - 1) / 4) * 7 - 3.5)
            PlayerLifecycle.Teleport(player, Config.CourseStart + offset)
        end
    end

    for _, checkpoint in ipairs(checkpoints) do
        local checkpointIndex = checkpoint:GetAttribute("CheckpointIndex")
        if type(checkpointIndex) == "number" then
            EventService.TrackConnection(checkpoint.Touched:Connect(function(hit)
                local character = hit:FindFirstAncestorOfClass("Model")
                local player = character and Players:GetPlayerFromCharacter(character)
                if player then onCheckpoint(player, checkpointIndex) end
            end))
        end
    end

    if finishPart then
        EventService.TrackConnection(finishPart.Touched:Connect(function(hit)
            local character = hit:FindFirstAncestorOfClass("Model")
            local player = character and Players:GetPlayerFromCharacter(character)
            if player then onFinish(player) end
        end))
    end

    if lava then
        EventService.TrackConnection(lava.Touched:Connect(function(hit)
            local character = hit:FindFirstAncestorOfClass("Model")
            local player = character and Players:GetPlayerFromCharacter(character)
            if player and alive[player] then eliminate(player, "Caíste para fora do percurso!", true) end
        end))
    end

    for count = Config.Countdown, 1, -1 do
        publish("PREPARA-TE", count, "Corre, salta e sabota os teus amigos!")
        task.wait(1)
    end
    if #alivePlayers() < Config.MinPlayers then
        transition("Cleanup", "CORRIDA CANCELADA", 0, "Participantes insuficientes")
        Arena.Destroy()
        transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
        return
    end

    transition("Active", "CORRIDA", Config.RoundDuration, "Chega primeiro e usa os botões de sabotagem!")
    for seconds = Config.RoundDuration, 1, -1 do
        if not RoundManager.IsActive() or winner or #alivePlayers() == 0 then break end
        publish("CORRIDA", seconds, "Vivos: " .. tostring(#alivePlayers()))
        task.wait(1)
    end

    cleanupRound(token)
end

local function recoverRound(err: any)
    warn("[DTTF] Erro na corrida; a recuperar:", err)
    if RoundManager.GetState() ~= "Waiting" then
        if RoundManager.GetState() ~= "Cleanup" then
            pcall(function() transition("Cleanup", "A RECUPERAR", 0, "A corrida foi terminada por segurança") end)
        end
    end
    EventService.Cleanup()
    Arena.Destroy()
    table.clear(participants)
    table.clear(alive)
    table.clear(finished)
    winner = nil
    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(function()
            task.wait(0.2)
            PlayerLifecycle.Teleport(player, Config.LobbyOrigin)
        end)
    end
    if RoundManager.GetState() == "Cleanup" then transition("Waiting", "À ESPERA", 0, "A ronda foi recuperada") end
end

task.spawn(function()
    while true do
        while #Players:GetPlayers() < Config.MinPlayers do
            publish("À ESPERA", 0, "À espera de " .. Config.MinPlayers .. " jogadores")
            task.wait(2)
        end
        transition("Intermission", "INTERVALO", Config.Intermission, "A corrida começa em breve")
        local cancelled = false
        for seconds = Config.Intermission, 1, -1 do
            if #Players:GetPlayers() < Config.MinPlayers then cancelled = true break end
            publish("INTERVALO", seconds, "Prepara-te para sabotar!")
            task.wait(1)
        end
        if cancelled then
            transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
        elseif #Players:GetPlayers() >= Config.MinPlayers then
            transition("Countdown", "PREPARA-TE", Config.Countdown, "A corrida vai começar")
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
