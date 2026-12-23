--!strict
local Players = game:GetService("Players")

local PlayerLifecycle = {}
local dependencies: any = nil
local characterConnections: {[Player]: RBXScriptConnection} = {}
local attached: {[Player]: boolean} = {}

function PlayerLifecycle.Init(config: any)
    dependencies = config
end

function PlayerLifecycle.Teleport(player: Player, position: Vector3): boolean
    if player.Parent ~= Players then return false end

    local character = player.Character
    local deadline = os.clock() + 5
    while not character and player.Parent == Players and os.clock() < deadline do
        task.wait(0.1)
        character = player.Character
    end
    if not character or player.Character ~= character or not character.Parent then return false end

    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then root = character:WaitForChild("HumanoidRootPart", 5) end
    if not root or not root:IsA("BasePart") or not character.Parent then return false end

    local humanoid = character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return false end

    local ok = pcall(function()
        character:PivotTo(CFrame.new(position + Vector3.new(0, 4, 0)))
    end)
    return ok
end

local function handleCharacter(player: Player, character: Model, wasParticipantWhenAdded: boolean)
    local humanoid = character:WaitForChild("Humanoid", 10)
    if humanoid and humanoid:IsA("Humanoid") then
        humanoid.Died:Connect(function()
            if dependencies.isParticipant(player) and dependencies.isAlive(player) then
                dependencies.eliminate(player, "Foste eliminado. Podes voltar na próxima ronda.", false)
            end
        end)
    end

    task.wait(0.15)
    if player.Parent ~= Players or player.Character ~= character then return end
    dependencies.applyCosmetic(player)

    local respawnedInRace = wasParticipantWhenAdded
        and dependencies.isParticipant(player)
        and dependencies.isAlive(player)

    if respawnedInRace then
        -- O servidor aplica o retorno ao último checkpoint; o jogador não é reinscrito.
        dependencies.eliminate(player, "Perdeste uma vida! Regressaste ao checkpoint.", false)
    else
        -- Jogadores que entram a meio da ronda ficam no lobby até à próxima partida.
        PlayerLifecycle.Teleport(player, dependencies.config.LobbyOrigin)
    end
end

function PlayerLifecycle.Attach(player: Player)
    if attached[player] then return end
    attached[player] = true
    characterConnections[player] = player.CharacterAdded:Connect(function(character)
        local wasParticipant = dependencies.isParticipant(player) and dependencies.isAlive(player)
        task.spawn(handleCharacter, player, character, wasParticipant)
    end)

    if player.Character then
        local wasParticipant = dependencies.isParticipant(player) and dependencies.isAlive(player)
        task.spawn(handleCharacter, player, player.Character, wasParticipant)
    end

    task.spawn(function()
        dependencies.data.Load(player)
        if player.Parent == Players then
            dependencies.applyCosmetic(player)
            dependencies.sync(player)
        end
    end)
end

function PlayerLifecycle.Release(player: Player)
    local connection = characterConnections[player]
    if connection and connection.Connected then connection:Disconnect() end
    characterConnections[player] = nil
    attached[player] = nil

    dependencies.onRemoving(player)
    dependencies.data.Release(player)
end

return PlayerLifecycle
