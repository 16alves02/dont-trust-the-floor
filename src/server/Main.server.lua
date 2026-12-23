--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RoundManager = require(script.Parent.RoundManager)
local EventService = require(script.Parent.EventService)
local Data = require(script.Parent.DataService)
local Arena = require(script.Parent.ArenaService)
local Economy = require(script.Parent.EconomyService)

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

local alive: {[Player]: boolean} = {}
local participants: {[Player]: boolean} = {}
local eliminatedAt: {[Player]: number} = {}
local characterAddedConnections: {[Player]: RBXScriptConnection} = {}

local function notify(player: Player, message: string)
    if player.Parent == Players then Notify:FireClient(player, message) end
end

local function sync(player: Player)
    local profile = Data.Public(player)
    if profile then DataEvent:FireClient(player, profile) end
end

local function alivePlayers(): {Player}
    local result = {}
    for player, isAlive in pairs(alive) do
        if isAlive and player.Parent == Players then
            table.insert(result, player)
        end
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
        Extra = extra or "",
    })
end

local function transition(nextState: string, phase: string, timeLeft: number, extra: string?)
    RoundManager.Transition(nextState, timeLeft, extra)
    publish(phase, timeLeft, extra)
end

local function teleport(player: Player, position: Vector3): boolean
    if player.Parent ~= Players then return false end
    local character = player.Character
    local deadline = os.clock() + 5
    while not character and player.Parent == Players and os.clock() < deadline do
        task.wait(0.1)
        character = player.Character
    end
    if not character or player.Character ~= character or not character.Parent then return false end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then
        root = character:WaitForChild("HumanoidRootPart", 5)
    end
    if not root or not root:IsA("BasePart") or not character.Parent then return false end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end

    local ok = pcall(function()
        character:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
    end)
    return ok
end

local function eliminate(player: Player, reason: string?, killCharacter: boolean?)
    local state = RoundManager.GetState()
    if state ~= "Countdown" and state ~= "Active" and state ~= "Results" then return end
    if not participants[player] or not alive[player] then return end

    local now = os.clock()
    if eliminatedAt[player] and now - eliminatedAt[player] < 0.25 then return end
    eliminatedAt[player] = now
    alive[player] = nil

    if killCharacter ~= false then
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then humanoid.Health = 0 end
    end
    if reason then notify(player, reason) else notify(player, "Foste eliminado! Não confies no chão.") end
    publish("SOBREVIVE", 0, "Jogadores eliminados")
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

    if not lobby:FindFirstChild("Platform") then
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
end

local function markDanger(tile: BasePart, color: Color3?, reason: string?)
    if RoundManager.GetState() ~= "Active" or not tile.Parent then return end
    Arena.Danger(tile, color)
    tile:SetAttribute("DangerReason", reason or "Piso perigoso!")

    local params = OverlapParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local parts = workspace:GetPartBoundsInBox(
        tile.CFrame * CFrame.new(0, 2.5, 0),
        Vector3.new(tile.Size.X, 6, tile.Size.Z),
        params
    )

    for _, part in ipairs(parts) do
        local model = part:FindFirstAncestorOfClass("Model")
        local player = model and Players:GetPlayerFromCharacter(model)
        if player and alive[player] then eliminate(player, reason or "Piso perigoso!") end
    end
end

local function runRandomEvent(token: number)
    local tiles = Arena.GetTiles()
    local eventIndex = math.random(1, 10)
    local message = "Evento inesperado! Continua a sobreviver."

    if eventIndex == 1 then
        for _, tile in ipairs(tiles) do
            if math.random() < 0.34 then markDanger(tile, nil, "Chão vermelho! Foste eliminado.") end
        end
        EventService.Delay(4, function()
            for _, tile in ipairs(tiles) do Arena.Safe(tile) end
        end)
        message = "CHÃO VERMELHO — evita as plataformas vermelhas!"
    elseif eventIndex == 2 then
        for _, tile in ipairs(tiles) do
            if math.random() < 0.2 then
                markDanger(tile, nil, "Plataforma a cair! Foste eliminado.")
                Arena.Drop(tile)
            end
        end
        message = "PLATAFORMAS A CAIR — mantém-te em movimento!"
    elseif eventIndex == 3 then
        local positions: {[Player]: Vector3} = {}
        for _, player in ipairs(alivePlayers()) do
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root and root:IsA("BasePart") then positions[player] = root.Position end
        end
        EventService.Delay(4, function()
            for player, position in pairs(positions) do
                local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if alive[player] and root and root:IsA("BasePart") and (root.Position - position).Magnitude > 6 then
                    eliminate(player, "Mexeste-te! Foste eliminado.")
                end
            end
        end)
        message = "NÃO TE MEXAS — quatro segundos!"
    elseif eventIndex == 4 then
        EventService.Delay(1.5, function()
            for _, tile in ipairs(tiles) do
                if tile.Parent and not tile:GetAttribute("Dropping") then
                    markDanger(tile, Color3.fromRGB(155, 65, 255), "Chão tóxico! Foste eliminado.")
                end
            end
            EventService.Delay(4, function()
                for _, tile in ipairs(tiles) do Arena.Safe(tile) end
            end)
        end)
        message = "CHÃO TÓXICO — prepara-te para saltar!"
    elseif eventIndex == 5 then
        for _, player in ipairs(alivePlayers()) do
            local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then EventService.SetHumanoidProperty(humanoid, "WalkSpeed", 25) end
        end
        EventService.Delay(6, function()
            for _, player in ipairs(Players:GetPlayers()) do
                local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                if humanoid then EventService.RestoreHumanoidProperty(humanoid, "WalkSpeed") end
            end
        end)
        message = "PISO TURBO — velocidade aumentada!"
    elseif eventIndex == 6 then
        local unsafe = {}
        for _, tile in ipairs(tiles) do
            if math.random() < 0.38 then
                tile.Color = Color3.fromRGB(50, 145, 255)
                tile:SetAttribute("Danger", false)
            else
                tile.Color = Color3.fromRGB(255, 125, 65)
                table.insert(unsafe, tile)
            end
        end
        EventService.Delay(1.5, function()
            for _, tile in ipairs(unsafe) do markDanger(tile, nil, "Plataforma laranja! Foste eliminado.") end
            EventService.Delay(4, function()
                for _, tile in ipairs(tiles) do Arena.Safe(tile) end
            end)
        end)
        message = "SÓ AZUL É SEGURO — encontra uma plataforma azul!"
    elseif eventIndex == 7 then
        for _, player in ipairs(alivePlayers()) do
            local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
            if humanoid then
                EventService.SetHumanoidProperty(humanoid, "UseJumpPower", true)
                EventService.SetHumanoidProperty(humanoid, "JumpPower", 90)
            end
        end
        EventService.Delay(6, function()
            for _, player in ipairs(Players:GetPlayers()) do
                local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
                if humanoid then
                    EventService.RestoreHumanoidProperty(humanoid, "JumpPower")
                    EventService.RestoreHumanoidProperty(humanoid, "UseJumpPower")
                end
            end
        end)
        message = "GRAVIDADE BAIXA — salta mais alto!"
    elseif eventIndex == 8 then
        for _, tile in ipairs(tiles) do
            if math.random() < 0.5 then
                markDanger(tile, nil, "Plataforma a cair! Foste eliminado.")
                Arena.Drop(tile)
            end
        end
        message = "MEIO MAPA — metade das plataformas vai cair!"
    elseif eventIndex == 9 then
        for _, player in ipairs(alivePlayers()) do
            local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
            if root and root:IsA("BasePart") then
                local delta = Config.ArenaOrigin - root.Position
                if delta.Magnitude > 1 then
                    root.AssemblyLinearVelocity = delta.Unit * 38 + Vector3.new(0, 12, 0)
                end
            end
        end
        message = "PUXÃO AO CENTRO — resiste à força!"
    elseif eventIndex == 10 then
        for _, tile in ipairs(tiles) do
            if math.random() < 0.28 then
                markDanger(tile, nil, "Telha instável! Foste eliminado.")
                for step = 1, 5 do
                    local offset = (step % 2 == 1) and 0.2 or 0
                    EventService.Delay((step - 1) * 0.14, function()
                        if tile.Parent then tile.Position += Vector3.new(0, offset, 0) end
                    end)
                end
                EventService.Delay(0.7, function()
                    if tile.Parent then tile.Position -= Vector3.new(0, 0.2, 0) end
                end)
                EventService.Delay(4, function()
                    if tile.Parent then Arena.Safe(tile) end
                end)
            end
        end
        message = "TELHAS INSTÁVEIS — cuidado com o chão!"
    end

    if EventService.IsCurrent(token) and RoundManager.IsActive() then
        for _, player in ipairs(Players:GetPlayers()) do notify(player, message) end
        publish("EVENTO", 0, message)
    end
end

local function handleCharacter(player: Player, character: Model, wasParticipantWhenAdded: boolean)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid and humanoid:IsA("Humanoid") then
        humanoid.Died:Connect(function()
            if participants[player] and alive[player] then
                eliminate(player, "Foste eliminado. Podes voltar na próxima ronda.", false)
            end
        end)
    end

    task.wait(0.15)
    if player.Parent ~= Players or player.Character ~= character then return end
    applyCosmetic(player)

    if wasParticipantWhenAdded and participants[player] and alive[player] then
        eliminate(player, "Respawn durante a ronda: eliminado.", false)
    end
    -- Um CharacterAdded nunca reinscreve o jogador como participante.
    teleport(player, Config.LobbyOrigin)
end

local function attachPlayer(player: Player)
    characterAddedConnections[player] = player.CharacterAdded:Connect(function(character)
        local wasParticipant = participants[player] == true and alive[player] == true
        task.spawn(handleCharacter, player, character, wasParticipant)
    end)
    if player.Character then
        local wasParticipant = participants[player] == true and alive[player] == true
        task.spawn(handleCharacter, player, player.Character, wasParticipant)
    end

    task.spawn(function()
        Data.Load(player)
        if player.Parent == Players then sync(player) end
    end)
end

local function releasePlayer(player: Player)
    alive[player] = nil
    participants[player] = nil
    Economy.Release(player)
    local characterConnection = characterAddedConnections[player]
    if characterConnection and characterConnection.Connected then characterConnection:Disconnect() end
    characterAddedConnections[player] = nil
    eliminatedAt[player] = nil
    Data.Release(player)
end

Buy.OnServerEvent:Connect(function(player: Player, itemId: any)
    Economy.Purchase(player, itemId)
end)

Players.PlayerAdded:Connect(attachPlayer)
Players.PlayerRemoving:Connect(releasePlayer)
for _, player in ipairs(Players:GetPlayers()) do attachPlayer(player) end

buildLobby()

local function finishRound(token: number)
    transition("Results", "FIM DA RONDA", 7, tostring(#alivePlayers()) .. " sobrevivente(s)")
    EventService.Cleanup()

    local survivors = alivePlayers()
    Economy.AwardRound(token, survivors)

    task.wait(7)
    transition("Cleanup", "A LIMPAR", 0, "A preparar a próxima ronda")

    for player in pairs(participants) do
        alive[player] = nil
        participants[player] = nil
    end

    for _, player in ipairs(Players:GetPlayers()) do
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        if not humanoid or humanoid.Health <= 0 then
            pcall(function() player:LoadCharacter() end)
        end
        task.spawn(function()
            task.wait(0.25)
            teleport(player, Config.LobbyOrigin)
        end)
        Data.Save(player)
    end

    Arena.Destroy()
    Economy.ForgetRound(token)
    transition("Waiting", "À ESPERA", 0, "A próxima ronda começa em breve")
end

local function recoverRound(err: any)
    warn("[DTF] Round failed; forcing cleanup:", err)
    local state = RoundManager.GetState()
    if state == "Countdown" or state == "Active" or state == "Results" then
        transition("Cleanup", "A RECUPERAR", 0, "A ronda foi terminada por segurança")
    end

    EventService.Cleanup()
    Arena.Destroy()
    table.clear(alive)
    table.clear(participants)
    table.clear(eliminatedAt)

    for _, player in ipairs(Players:GetPlayers()) do
        task.spawn(function()
            if not player.Character then pcall(function() player:LoadCharacter() end) end
            task.wait(0.2)
            teleport(player, Config.LobbyOrigin)
        end)
    end

    if RoundManager.GetState() == "Cleanup" then
        transition("Waiting", "À ESPERA", 0, "A ronda anterior foi recuperada")
    end
end

local function startRound()
    local token = RoundManager.BeginRound()
    EventService.Begin(token)
    table.clear(alive)
    table.clear(participants)
    table.clear(eliminatedAt)

    Arena.Build()
    EventService.AddCleanup(function()
        for _, tile in ipairs(Arena.GetTiles()) do Arena.Safe(tile) end
    end)

    local players = Players:GetPlayers()
    for index, player in ipairs(players) do
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid and humanoid.Health > 0 then
            participants[player] = true
            alive[player] = true
            local angle = index / math.max(#players, 1) * math.pi * 2
            teleport(player, Config.ArenaOrigin + Vector3.new(math.cos(angle) * 15, 0, math.sin(angle) * 15))
        end
    end

    for _, tile in ipairs(Arena.GetTiles()) do
        EventService.TrackConnection(tile.Touched:Connect(function(hit)
            if not RoundManager.IsActive() or not tile.Parent or not tile:GetAttribute("Danger") then return end
            local model = hit:FindFirstAncestorOfClass("Model")
            local player = model and Players:GetPlayerFromCharacter(model)
            if not player or not alive[player] then return end

            local root = model:FindFirstChild("HumanoidRootPart")
            if not root or not root:IsA("BasePart") then return end
            if (root.Position - tile.Position).Magnitude > tile.Size.Magnitude + 6 then return end
            local reason = tile:GetAttribute("DangerReason")
            eliminate(player, type(reason) == "string" and reason or "Piso perigoso!")
        end))
    end

    for count = 3, 1, -1 do
        publish("PREPARA-TE", count, "Não confies no chão")
        if #alivePlayers() == 0 then break end
        task.wait(1)
    end

    if #alivePlayers() < Config.MinPlayers then
        transition("Cleanup", "RONDA CANCELADA", 0, "Participantes insuficientes")
        EventService.Cleanup()
        Arena.Destroy()
        table.clear(participants)
        table.clear(alive)
        transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
        return
    end

    transition("Active", "SOBREVIVE", Config.RoundDuration, "Sobrevive aos eventos")
    local untilEvent = Config.EventInterval

    for seconds = Config.RoundDuration, 1, -1 do
        if not RoundManager.IsActive() or #alivePlayers() <= 1 then break end

        publish("SOBREVIVE", seconds, "Sobrevive aos eventos")
        untilEvent -= 1
        if untilEvent <= 0 then
            untilEvent = Config.EventInterval
            runRandomEvent(token)
        end
        task.wait(1)
    end

    finishRound(token)
end

task.spawn(function()
    while true do
        while #Players:GetPlayers() < Config.MinPlayers do
            if RoundManager.GetState() == "Waiting" then publish("À ESPERA", 0, "À espera de " .. Config.MinPlayers .. " jogadores") end
            task.wait(2)
        end

        transition("Intermission", "INTERVALO", Config.Intermission, "A próxima ronda está quase a começar")
        local cancelled = false
        for seconds = Config.Intermission, 1, -1 do
            if #Players:GetPlayers() < Config.MinPlayers then
                cancelled = true
                break
            end
            publish("INTERVALO", seconds, "A próxima ronda está quase a começar")
            task.wait(1)
        end

        if cancelled then
            transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
        elseif #Players:GetPlayers() >= Config.MinPlayers then
            transition("Countdown", "PREPARA-TE", 3, "A ronda vai começar")
            local ok, err = pcall(startRound)
            if not ok then recoverRound(err) end
        else
            transition("Waiting", "À ESPERA", 0, "À espera de jogadores")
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
