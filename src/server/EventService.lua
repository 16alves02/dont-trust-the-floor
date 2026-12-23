--!strict
local EventService = {}

local currentToken: number? = nil
local cleanups = {}
local connections = {}
local originalProperties = {}
local scheduled = {}

local function restoreProperties()
    for humanoid, properties in pairs(originalProperties) do
        if humanoid.Parent then
            for property, value in pairs(properties) do
                pcall(function()
                    (humanoid :: any)[property] = value
                end)
            end
        end
    end
    table.clear(originalProperties)
end

function EventService.Begin(token: number)
    EventService.Cleanup()
    currentToken = token
end

function EventService.IsCurrent(token: number): boolean
    return currentToken == token
end

function EventService.TrackConnection(connection: RBXScriptConnection)
    table.insert(connections, connection)
    return connection
end

function EventService.AddCleanup(callback: () -> ())
    table.insert(cleanups, callback)
end

function EventService.Delay(seconds: number, callback: () -> ())
    local token = currentToken
    if token == nil then return end

    local cancelled = false
    local handle = { Cancel = function() cancelled = true end }
    table.insert(scheduled, handle)

    task.delay(seconds, function()
        if cancelled or currentToken ~= token then return end
        if not game:GetService("RunService"):IsServer() then return end
        local ok, err = pcall(callback)
        if not ok then warn("[DTF] Event callback failed:", err) end
    end)
    return handle
end

function EventService.SetHumanoidProperty(humanoid: Humanoid, property: string, value: any)
    if not humanoid.Parent then return end
    local properties = originalProperties[humanoid]
    if not properties then
        properties = {}
        originalProperties[humanoid] = properties
    end
    if properties[property] == nil then
        properties[property] = (humanoid :: any)[property]
    end
    (humanoid :: any)[property] = value
end

function EventService.Cleanup()
    -- Invalidar primeiro: callbacks já agendados deixam de poder alterar a ronda.
    currentToken = nil

    for _, handle in ipairs(scheduled) do
        handle.Cancel()
    end
    table.clear(scheduled)

    for _, connection in ipairs(connections) do
        if connection.Connected then connection:Disconnect() end
    end
    table.clear(connections)

    restoreProperties()

    for index = #cleanups, 1, -1 do
        local ok, err = pcall(cleanups[index])
        if not ok then warn("[DTF] Cleanup failed:", err) end
    end
    table.clear(cleanups)
end

return EventService
