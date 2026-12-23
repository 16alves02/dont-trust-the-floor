--!strict
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local Arena = {}

local folder: Folder? = nil
local checkpoints: {BasePart} = {}
local trapStations: {BasePart} = {}
local finishPart: BasePart? = nil
local lava: BasePart? = nil

local COLORS = {
    Color3.fromRGB(55, 190, 255),
    Color3.fromRGB(255, 105, 115),
    Color3.fromRGB(255, 205, 75),
    Color3.fromRGB(145, 110, 255),
}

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

function Arena.Build(onTrapTriggered: (Player, Vector3) -> ())
    Arena.Destroy()
    folder = Instance.new("Folder")
    folder.Name = "DTF_Course"
    folder.Parent = workspace

    table.clear(checkpoints)
    table.clear(trapStations)

    local start = Config.CourseStart
    makePart("StartPlatform", Vector3.new(34, 3, 34), start, Color3.fromRGB(35, 45, 70), Enum.Material.Slate)

    -- Percurso compacto com saltos alternados e plataformas largas o suficiente para mobile.
    local path = {
        Vector3.new(0, 1, 16), Vector3.new(7, 2, 31), Vector3.new(0, 3, 46),
        Vector3.new(-7, 4, 61), Vector3.new(0, 5, 76), Vector3.new(7, 6, 91),
        Vector3.new(0, 7, 106), Vector3.new(-7, 8, 121), Vector3.new(0, 9, 136),
        Vector3.new(7, 10, 151), Vector3.new(0, 11, 166), Vector3.new(0, 12, 181),
    }

    for index, offset in ipairs(path) do
        local position = start + offset
        local platform = makePart("Platform_" .. index, Vector3.new(index % 3 == 0 and 20 or 18, 2, 16), position, COLORS[((index - 1) % #COLORS) + 1])
        platform:SetAttribute("CourseIndex", index)
        if index == 4 or index == 8 then
            local checkpoint = makePart("Checkpoint_" .. index, Vector3.new(16, 0.35, 16), position + Vector3.new(0, 1.2, 0), Color3.fromRGB(90, 255, 160), Enum.Material.Neon)
            checkpoint.CanCollide = false
            checkpoint:SetAttribute("CheckpointIndex", index)
            table.insert(checkpoints, checkpoint)
        end
    end

    -- Consolas físicas com ProximityPrompt: o servidor valida proximidade e cooldown.
    for index, pathIndex in ipairs({3, 7, 10}) do
        local basePosition = start + path[pathIndex]
        local stationPosition = basePosition + Vector3.new(10, 2, 0)
        local station = makePart("TrapConsole_" .. index, Vector3.new(4, 3, 4), stationPosition, Color3.fromRGB(255, 55, 75), Enum.Material.Neon)
        station:SetAttribute("TrapStation", true)
        local prompt = Instance.new("ProximityPrompt")
        prompt.Name = "ActivateTrap"
        prompt.ActionText = "ATIVAR ARMADILHA"
        prompt.ObjectText = "BOTÃO DO CAOS"
        prompt.HoldDuration = 0.35
        prompt.MaxActivationDistance = 11
        prompt.RequiresLineOfSight = false
        prompt.KeyboardKeyCode = Enum.KeyCode.E
        prompt.GamepadKeyCode = Enum.KeyCode.ButtonX
        prompt.Parent = station
        prompt.Triggered:Connect(function(player)
            if station.Parent then onTrapTriggered(player, station.Position) end
        end)
        table.insert(trapStations, station)
    end

    finishPart = makePart("FinishGate", Vector3.new(30, 12, 4), start + Vector3.new(0, 7, 200), Color3.fromRGB(75, 255, 150), Enum.Material.Neon)
    finishPart.Transparency = 0.55
    finishPart.CanCollide = false

    lava = makePart("Lava", Vector3.new(180, 2, 300), start + Vector3.new(0, -20, 112), Color3.fromRGB(255, 65, 45), Enum.Material.Neon)
    lava.CanCollide = false

    return checkpoints, finishPart, lava
end

function Arena.GetCheckpoints(): {BasePart}
    return checkpoints
end

function Arena.GetFinish(): BasePart?
    return finishPart
end

function Arena.GetLava(): BasePart?
    return lava
end

function Arena.Destroy()
    if folder then folder:Destroy() end
    folder = nil
    finishPart = nil
    lava = nil
    table.clear(checkpoints)
    table.clear(trapStations)
end

return Arena
