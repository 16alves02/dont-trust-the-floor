--!strict
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local EventService = require(script.Parent.EventService)
local Arena = {}

local folder: Folder? = nil
local active = false
local lastUse: {[string]: number} = {}
local fakeBridge: {BasePart} = {}
local lasers: {{Part: BasePart, Z: number, Phase: number}} = {}
local rotatingPlatforms: {{Part: BasePart, Angle: number}} = {}
local laserHitAt: {[Player]: number} = {}
local laserBoostUntil = 0
local rotationDirection = 1
local checkpointPart: BasePart? = nil
local finishPart: BasePart? = nil

local function makePart(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material?): Part
    local part = Instance.new("Part")
    part.Name = name
    part.Size = size
    part.Position = position
    part.Anchored = true
    part.Color = color
    part.Material = material or Enum.Material.SmoothPlastic
    part.TopSurface = Enum.SurfaceType.Smooth
    part.BottomSurface = Enum.SurfaceType.Smooth
    part.Parent = folder
    return part
end

local function playerFromHit(hit: BasePart): Player?
    local character = hit:FindFirstAncestorOfClass("Model")
    if not character then return nil end
    return Players:GetPlayerFromCharacter(character)
end

local function addWorldLabel(part: BasePart, title: string, subtitle: string?): TextLabel
    local gui = Instance.new("BillboardGui")
    gui.Name = "AccessibilityLabel"
    gui.Adornee = part
    gui.Size = UDim2.fromOffset(230, 62)
    gui.StudsOffset = Vector3.new(0, 3.2, 0)
    gui.AlwaysOnTop = true
    gui.MaxDistance = 150
    gui.Parent = part

    local frame = Instance.new("Frame")
    frame.Size = UDim2.fromScale(1, 1)
    frame.BackgroundColor3 = Color3.fromRGB(5, 10, 20)
    frame.BackgroundTransparency = 0.08
    frame.Parent = gui

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.new(1, 1, 1)
    stroke.Thickness = 2
    stroke.Parent = frame

    local label = Instance.new("TextLabel")
    label.Name = "Label"
    label.BackgroundTransparency = 1
    label.Size = UDim2.new(1, -8, 1, -4)
    label.Position = UDim2.fromOffset(4, 2)
    label.Font = Enum.Font.GothamBlack
    label.Text = subtitle and (title .. "\n" .. subtitle) or title
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.15
    label.TextScaled = true
    label.TextWrapped = true
    label.Parent = frame
    return label
end

local function trackTouched(part: BasePart, callback: (Player) -> ())
    EventService.TrackConnection(part.Touched:Connect(function(hit)
        local player = playerFromHit(hit)
        if player then callback(player) end
    end))
end

local function announce(handlers: any, player: Player, trapName: string, sound: string?)
    handlers.notifyAll((sound and ("[SFX:" .. sound .. "] ") or "") .. player.DisplayName .. " ativou " .. trapName .. "!")
end

local function addPrompt(name: string, position: Vector3, actionText: string, objectText: string, cooldown: number, handlers: any, callback: (Player) -> ())
    local button = makePart(name, Vector3.new(4, 2, 4), position, Color3.fromRGB(255, 65, 85), Enum.Material.Neon)
    button.CanCollide = true
    local markerNames = {
        Button_FakeBridge = "BOTÃO 1 • PONTE FALSA",
        Button_LaserBoost = "BOTÃO 2 • ACELERAR LASERS",
        Button_RotationReverse = "BOTÃO 3 • INVERTER GIRO",
        Button_Shockwave = "BOTÃO 4 • ONDA DE CHOQUE",
        Button_MazeLock = "BOTÃO 5 • BLOQUEAR SAÍDA",
    }
    addWorldLabel(button, markerNames[name] or actionText, "INTERAGE PARA ATIVAR")
    local prompt = Instance.new("ProximityPrompt")
    prompt.Name = "Activate"
    prompt.ActionText = actionText
    prompt.ObjectText = objectText
    prompt.HoldDuration = 0.25
    prompt.MaxActivationDistance = 11
    prompt.RequiresLineOfSight = false
    prompt.KeyboardKeyCode = Enum.KeyCode.E
    prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
    prompt.Parent = button
    EventService.TrackConnection(prompt.Triggered:Connect(function(player)
        if not active or not handlers.isAlive(player) then return end
        local now = os.clock()
        if (lastUse[name] or 0) > now then
            handlers.notify(player, "Este botão ainda está a recarregar.")
            return
        end
        local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
        if not root or (root.Position - button.Position).Magnitude > 15 then return end
        lastUse[name] = now + cooldown
        callback(player)
    end))
    return button
end

local function addStageSign(stage: number, title: string, position: Vector3)
    local sign = makePart("StageSign_" .. stage, Vector3.new(18, 7, 1), position, Color3.fromRGB(20, 25, 45), Enum.Material.Slate)
    local gui = Instance.new("BillboardGui")
    gui.Name = "StageLabel"
    gui.Size = UDim2.fromOffset(260, 56)
    gui.StudsOffset = Vector3.new(0, 6, 0)
    gui.AlwaysOnTop = true
    gui.Parent = sign
    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBlack
    label.Text = string.format("FASE %d  •  %s", stage, title)
    label.TextColor3 = Color3.new(1, 1, 1)
    label.TextStrokeTransparency = 0.2
    label.TextScaled = true
    label.Parent = gui
end

function Arena.Build(handlers: any)
    Arena.Destroy()
    folder = Instance.new("Folder")
    folder.Name = "DTF_Course"
    folder.Parent = workspace
    active = true
    table.clear(lastUse)
    table.clear(fakeBridge)
    table.clear(lasers)
    table.clear(rotatingPlatforms)
    table.clear(laserHitAt)
    laserBoostUntil = 0
    rotationDirection = 1
    checkpointPart = nil
    finishPart = nil

    local baseY = 8
    makePart("StartPlatform", Vector3.new(34, 3, 24), Vector3.new(0, baseY, 0), Color3.fromRGB(35, 45, 70), Enum.Material.Slate)

    -- FASE 1 — ponte falsa: os ladrilhos desaparecem durante três segundos.
    addStageSign(1, "PONTE FALSA", Vector3.new(0, 18, 17))
    for index = 1, 6 do
        local tile = makePart("FakeBridge_" .. index, Vector3.new(13, 1.5, 9), Vector3.new(0, baseY, 22 + (index - 1) * 10), Color3.fromRGB(70, 180, 255))
        tile:SetAttribute("BridgeTile", true)
        table.insert(fakeBridge, tile)
    end
    makePart("BridgeSideWalk", Vector3.new(12, 2, 12), Vector3.new(-15, baseY, 48), Color3.fromRGB(35, 45, 70))
    addPrompt("Button_FakeBridge", Vector3.new(-15, baseY + 2, 48), "Desaparecer ponte", "PONTE FALSA", 5, handlers, function(player)
        announce(handlers, player, "a Ponte Falsa", "Alert")
        for _, tile in ipairs(fakeBridge) do
            tile.Transparency = 0.85
            tile.CanCollide = false
        end
        EventService.Delay(3, function()
            for _, tile in ipairs(fakeBridge) do
                if tile.Parent then
                    tile.Transparency = 0
                    tile.CanCollide = true
                end
            end
        end)
    end)

    -- FASE 2 — lasers móveis; o botão acelera-os durante cinco segundos.
    makePart("LaserCorridorFloor", Vector3.new(32, 2, 78), Vector3.new(0, baseY, 112), Color3.fromRGB(42, 48, 72), Enum.Material.Metal)
    makePart("LaserWallLeft", Vector3.new(2, 13, 78), Vector3.new(-16, baseY + 7, 112), Color3.fromRGB(45, 55, 85))
    makePart("LaserWallRight", Vector3.new(2, 13, 78), Vector3.new(16, baseY + 7, 112), Color3.fromRGB(45, 55, 85))
    addStageSign(2, "CORREDOR DE LASERS", Vector3.new(0, 18, 76))
    for index, z in ipairs({91, 112, 133}) do
        local laser = makePart("MovingLaser_" .. index, Vector3.new(29, 1.8, 1.8), Vector3.new(0, baseY + 7, z), Color3.fromRGB(255, 245, 180), Enum.Material.Neon)
        laser.CanCollide = false
        table.insert(lasers, {Part = laser, Z = z, Phase = index * 1.7})
    end
    addWorldLabel(workspace.DTF_Course:FindFirstChild("LaserWallLeft") :: BasePart, "PERIGO • LASERS", "TOCAR NO FEIXE FAZ-TE RECUAR")
    addPrompt("Button_LaserBoost", Vector3.new(13, baseY + 2, 112), "Acelerar lasers", "SOBRECARGA", 8, handlers, function(player)
        laserBoostUntil = os.clock() + 5
        announce(handlers, player, "a Sobrecarga dos Lasers", "Alert")
        EventService.Delay(5, function()
            if active then handlers.notifyAll("Os lasers voltaram à velocidade normal.") end
        end)
    end)

    -- FASE 3 — plataformas retangulares que rodam; o botão inverte o sentido.
    makePart("RotationApproach", Vector3.new(28, 2, 18), Vector3.new(0, baseY, 163), Color3.fromRGB(42, 48, 72))
    makePart("RotationExit", Vector3.new(28, 2, 18), Vector3.new(0, baseY, 237), Color3.fromRGB(42, 48, 72))
    addStageSign(3, "PLATAFORMAS GIRATÓRIAS", Vector3.new(0, 18, 174))
    for index, z in ipairs({181, 198, 215, 232}) do
        local platform = makePart("RotatingPlatform_" .. index, Vector3.new(21, 1.5, 13), Vector3.new(0, baseY + 1, z), Color3.fromRGB(235, 235, 245), Enum.Material.Metal)
        table.insert(rotatingPlatforms, {Part = platform, Angle = 0})
        addWorldLabel(platform, "GIRO " .. tostring(index), "PLATAFORMA MÓVEL")
    end
    addPrompt("Button_RotationReverse", Vector3.new(13, baseY + 2, 207), "Inverter rotação", "CONTROLO DE ROTAÇÃO", 5, handlers, function(player)
        rotationDirection *= -1
        announce(handlers, player, "a Inversão das Plataformas", "Alert")
    end)

    -- FASE 4 — escada de saltos e onda de choque com um segundo de aviso.
    makePart("JumpStageBase", Vector3.new(30, 2, 15), Vector3.new(0, baseY, 254), Color3.fromRGB(42, 48, 72))
    addStageSign(4, "ESCADA DE SALTOS", Vector3.new(0, 18, 263))
    for index = 1, 7 do
        local step = makePart("JumpStep_" .. index, Vector3.new(17, 2, 7), Vector3.new((index % 2 == 0) and 5 or -5, baseY + index * 2, 270 + (index - 1) * 10), Color3.fromRGB(120, 110, 255))
        step.Material = Enum.Material.Neon
    end
    addPrompt("Button_Shockwave", Vector3.new(14, baseY + 2, 310), "Onda de choque", "AVISO DE SABOTAGEM", 5, handlers, function(player)
        announce(handlers, player, "a Onda de Choque", "Alert")
        local warning = makePart("ShockwaveWarning", Vector3.new(2, 0.35, 2), Vector3.new(0, baseY + 0.5, 310), Color3.fromRGB(255, 35, 65), Enum.Material.Neon)
        warning.Shape = Enum.PartType.Cylinder
        warning.CanCollide = false
        warning.CanTouch = false
        warning.CFrame = CFrame.new(warning.Position) * CFrame.Angles(0, 0, math.rad(90))
        Debris:AddItem(warning, 1.2)
        local warningTween = TweenService:Create(warning, TweenInfo.new(1), {Size = Vector3.new(2, 72, 72), Transparency = 0.35})
        warningTween:Play()
        EventService.AddCleanup(function() warningTween:Cancel() end)
        EventService.Delay(1, function()
            if not active then return end
            local blast = makePart("ShockwaveBlast", Vector3.new(2, 2, 2), Vector3.new(0, baseY + 4, 310), Color3.fromRGB(255, 90, 45), Enum.Material.Neon)
            blast.Shape = Enum.PartType.Ball
            blast.CanCollide = false
            blast.CanTouch = false
            local blastTween = TweenService:Create(blast, TweenInfo.new(0.9), {Size = Vector3.new(72, 72, 72), Transparency = 1})
            blastTween:Play()
            Debris:AddItem(blast, 1)
            for _, target in ipairs(Players:GetPlayers()) do
                if target ~= player and handlers.isAlive(target) then
                    local root = target.Character and target.Character:FindFirstChild("HumanoidRootPart")
                    if root then
                        local delta = root.Position - blast.Position
                        if delta.Magnitude <= 36 then
                            local direction = delta.Magnitude > 0.1 and delta.Unit or Vector3.new(0, 1, 0)
                            root.AssemblyLinearVelocity = direction * 82 + Vector3.new(0, 38, 0)
                        end
                    end
                end
            end
            handlers.notifyAll("[SFX:Explosion] BOOM! Onda de choque ativada.")
        end)
    end)

    -- Ligação curta entre a escada e o labirinto.
    makePart("MazeEntry", Vector3.new(24, 2, 12), Vector3.new(0, baseY, 339), Color3.fromRGB(42, 48, 72))

    -- FASE 5 — labirinto com duas saídas; uma delas fica bloqueada por quatro segundos.
    makePart("MazeFloor", Vector3.new(34, 2, 92), Vector3.new(0, baseY, 391), Color3.fromRGB(42, 48, 72))
    addStageSign(5, "LABIRINTO DE PORTAS", Vector3.new(0, 18, 351))
    local wallColor = Color3.fromRGB(70, 80, 110)
    for _, spec in ipairs({
        {Vector3.new(2, 12, 35), Vector3.new(-10, baseY + 6, 365)},
        {Vector3.new(2, 12, 35), Vector3.new(10, baseY + 6, 382)},
        {Vector3.new(18, 12, 2), Vector3.new(-1, baseY + 6, 400)},
        {Vector3.new(2, 12, 25), Vector3.new(-4, baseY + 6, 418)},
    }) do
        makePart("MazeWall", spec[1], spec[2], wallColor, Enum.Material.Concrete)
    end
    local leftGate = makePart("MazeExitLeft", Vector3.new(5, 10, 2), Vector3.new(-8, baseY + 5, 430), Color3.fromRGB(245, 245, 245), Enum.Material.Neon)
    local rightGate = makePart("MazeExitRight", Vector3.new(5, 10, 2), Vector3.new(8, baseY + 5, 430), Color3.fromRGB(245, 245, 245), Enum.Material.Neon)
    leftGate.Transparency = 0.55
    rightGate.Transparency = 0.55
    leftGate.CanCollide = false
    rightGate.CanCollide = false
    local leftGateLabel = addWorldLabel(leftGate, "SAÍDA A", "ABERTA")
    local rightGateLabel = addWorldLabel(rightGate, "SAÍDA B", "ABERTA")
    addPrompt("Button_MazeLock", Vector3.new(14, baseY + 2, 395), "Trancar uma saída", "FECHO DO LABIRINTO", 8, handlers, function(player)
        local lockLeft = math.random(1, 2) == 1
        local gate = lockLeft and leftGate or rightGate
        local gateLabel = lockLeft and leftGateLabel or rightGateLabel
        gate.Transparency = 0.05
        gate.CanCollide = true
        gateLabel.Text = (lockLeft and "SAÍDA A" or "SAÍDA B") .. "\nBLOQUEADA • 4s"
        announce(handlers, player, "o Bloqueio do Labirinto", "Alert")
        EventService.Delay(4, function()
            if gate.Parent then
                gate.Transparency = 0.55
                gate.CanCollide = false
                gateLabel.Text = (lockLeft and "SAÍDA A" or "SAÍDA B") .. "\nABERTA"
            end
        end)
    end)

    -- FASE 6 — reta final, checkpoint intermédio e portal de vitória.
    makePart("FinalRunway", Vector3.new(30, 2, 150), Vector3.new(0, baseY, 515), Color3.fromRGB(35, 52, 72), Enum.Material.Metal)
    addStageSign(6, "RETA FINAL", Vector3.new(0, 18, 452))
    checkpointPart = makePart("FinalCheckpoint", Vector3.new(26, 0.5, 5), Vector3.new(0, baseY + 1.3, 535), Color3.fromRGB(80, 255, 155), Enum.Material.Neon)
    checkpointPart.CanCollide = false
    addWorldLabel(checkpointPart, "CHECKPOINT", "PONTO DE RECUPERAÇÃO")
    trackTouched(checkpointPart, function(player)
        if handlers.isAlive(player) then handlers.onCheckpoint(player, 1, Vector3.new(0, baseY + 5, 535)) end
    end)

    finishPart = makePart("VictoryPortal", Vector3.new(24, 16, 3), Vector3.new(0, baseY + 8, 580), Color3.fromRGB(80, 255, 155), Enum.Material.Neon)
    finishPart.Transparency = 0.35
    finishPart.CanCollide = false
    addWorldLabel(finishPart, "META", "TOCA NO PORTAL PARA TERMINAR")
    trackTouched(finishPart, function(player)
        if handlers.isAlive(player) then handlers.onFinish(player) end
    end)

    local killPlane = makePart("ReturnPlane", Vector3.new(220, 2, 650), Vector3.new(0, -18, 300), Color3.fromRGB(255, 50, 50), Enum.Material.Neon)
    killPlane.Transparency = 0.8
    killPlane.CanCollide = false
    trackTouched(killPlane, function(player)
        if handlers.isAlive(player) then handlers.onHit(player, "Caíste da torre! Regressaste ao último checkpoint.", true) end
    end)

    -- Movimento e colisão dos lasers são verificados no servidor.
    -- CFrame em peças ancoradas não é uma base fiável para depender apenas de Touched.
    local lastLaserScan = 0
    local overlapParams = OverlapParams.new()
    overlapParams.FilterType = Enum.RaycastFilterType.Exclude
    overlapParams.FilterDescendantsInstances = {folder}

    local heartbeat = RunService.Heartbeat:Connect(function(deltaTime)
        if not active then return end
        local now = os.clock()
        local laserSpeed = now < laserBoostUntil and 4.5 or 1.5
        for _, item in ipairs(lasers) do
            if item.Part.Parent then
                item.Part.Position = Vector3.new(math.sin(now * laserSpeed + item.Phase) * 6, baseY + 7 + math.sin(now * laserSpeed * 0.7 + item.Phase) * 2, item.Z)
            end
        end
        for _, item in ipairs(rotatingPlatforms) do
            if item.Part.Parent then
                item.Angle += deltaTime * 0.9 * rotationDirection
                item.Part.CFrame = CFrame.new(item.Part.Position) * CFrame.Angles(0, item.Angle, 0)
            end
        end

        if now - lastLaserScan >= 0.1 then
            lastLaserScan = now
            for _, item in ipairs(lasers) do
                if item.Part.Parent then
                    for _, hit in ipairs(workspace:GetPartBoundsInBox(item.Part.CFrame, item.Part.Size, overlapParams)) do
                        local player = playerFromHit(hit)
                        if player and handlers.isAlive(player) and (laserHitAt[player] or 0) <= now then
                            laserHitAt[player] = now + 1
                            handlers.onHit(player, "Atingido por um laser! Regressaste ao último checkpoint.")
                            break
                        end
                    end
                end
            end
        end
    end)
    EventService.TrackConnection(heartbeat)

    EventService.AddCleanup(function()
        active = false
        for _, tile in ipairs(fakeBridge) do
            if tile.Parent then tile.Transparency = 0; tile.CanCollide = true end
        end
    end)

    return checkpointPart, finishPart
end

function Arena.Destroy()
    active = false
    if folder then folder:Destroy() end
    folder = nil
    table.clear(lastUse)
    table.clear(fakeBridge)
    table.clear(lasers)
    table.clear(rotatingPlatforms)
    table.clear(laserHitAt)
    checkpointPart = nil
    finishPart = nil
end

return Arena
