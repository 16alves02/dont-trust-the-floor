--!strict
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local Debris = game:GetService("Debris")
local TextChatService = game:GetService("TextChatService")

local player = Players.LocalPlayer
local Config = require(ReplicatedStorage.Shared.Config)
local remotes = ReplicatedStorage:WaitForChild("DTF_Remotes")
local State = remotes:WaitForChild("State") :: RemoteEvent
local Notify = remotes:WaitForChild("Notify") :: RemoteEvent
local DataEvent = remotes:WaitForChild("Data") :: RemoteEvent
local RequestData = remotes:WaitForChild("RequestData") :: RemoteEvent
local Buy = remotes:WaitForChild("Buy") :: RemoteEvent
local UseEmote = remotes:WaitForChild("UseEmote") :: RemoteEvent
local SkipStageRequest = remotes:WaitForChild("SkipStageRequest") :: RemoteEvent

local gui = Instance.new("ScreenGui")
gui.Name = "DTF_HUD"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 20
gui.Parent = player:WaitForChild("PlayerGui")

local function make(className: string, name: string, parent: Instance, props: {[string]: any}): Instance
    local object = Instance.new(className)
    object.Name = name
    for key, value in pairs(props) do (object :: any)[key] = value end
    object.Parent = parent
    return object
end

local function corner(object: Instance, radius: number)
    make("UICorner", "Corner", object, {CornerRadius = UDim.new(0, radius)})
end

local top = make("Frame", "Top", gui, {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10),
    Size = UDim2.new(0.96, 0, 0, 78), BackgroundColor3 = Color3.fromRGB(18, 22, 38),
    BackgroundTransparency = 0.04,
})
corner(top, 14)
make("UIStroke", "Stroke", top, {Color = Color3.fromRGB(255, 75, 95), Thickness = 2})
make("TextLabel", "Title", top, {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 5), Size = UDim2.new(0.76, -10, 0, 27),
    Font = Enum.Font.GothamBlack, Text = "DON'T TRUST YOUR FRIEND", TextColor3 = Color3.new(1,1,1),
    TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
})
local phase = make("TextLabel", "Phase", top, {
    BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 36), Size = UDim2.new(0.76, -10, 0, 30),
    Font = Enum.Font.GothamBold, Text = "À ESPERA DE 4 JOGADORES",
    TextColor3 = Color3.fromRGB(255, 115, 125), TextScaled = true,
    TextXAlignment = Enum.TextXAlignment.Left,
})
local timer = make("TextLabel", "Timer", top, {
    BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5),
    Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.new(0.2, 0, 0.72, 0),
    Font = Enum.Font.GothamBlack, Text = "--:--",
    TextColor3 = Color3.fromRGB(255, 220, 90), TextScaled = true,
})

local stats = make("TextLabel", "Stats", gui, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(0.98, 0, 0, 96),
    Size = UDim2.new(0, 190, 0, 34), BackgroundColor3 = Color3.fromRGB(18, 22, 38),
    Text = "MOEDAS 0  |  VITÓRIAS 0", TextColor3 = Color3.new(1,1,1),
    Font = Enum.Font.GothamBold, TextScaled = true,
})
corner(stats, 9)

local notice = make("TextLabel", "Notice", gui, {
    AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 0.19),
    Size = UDim2.new(0.9, 0, 0, 54), BackgroundColor3 = Color3.fromRGB(25, 25, 42),
    Text = "", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBlack,
    TextScaled = true, Visible = false,
})
corner(notice, 13)
make("UIStroke", "NoticeStroke", notice, {Color = Color3.fromRGB(255, 85, 100), Thickness = 1.5})

local shopButton = make("TextButton", "ShopButton", gui, {
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(0.98, 0, 0.97, 0),
    Size = UDim2.new(0, 126, 0, 44), BackgroundColor3 = Color3.fromRGB(65, 125, 255),
    Text = "LOJA", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBlack, TextScaled = true,
})
corner(shopButton, 11)

local skipButton: TextButton? = nil
if (Config.SkipStageProductId or 0) > 0 then
    skipButton = make("TextButton", "SkipStageButton", gui, {
        AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -258, 0.97, 0),
        Size = UDim2.new(0, 112, 0, 44), BackgroundColor3 = Color3.fromRGB(205, 125, 45),
        Text = "PULAR FASE", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBlack, TextScaled = true,
    }) :: TextButton
    corner(skipButton, 11)
    skipButton.Activated:Connect(function() SkipStageRequest:FireServer() end)
end

local emoteButton = make("TextButton", "EmoteButton", gui, {
    AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -138, 0.97, 0),
    Size = UDim2.new(0, 112, 0, 44), BackgroundColor3 = Color3.fromRGB(175, 85, 190),
    Text = "EMOTE", TextColor3 = Color3.new(1,1,1), Font = Enum.Font.GothamBlack, TextScaled = true,
})
corner(emoteButton, 11)
emoteButton.Activated:Connect(function() UseEmote:FireServer() end)

local shop = make("Frame", "Shop", gui, {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.new(0.88, 0, 0.62, 0), BackgroundColor3 = Color3.fromRGB(22, 24, 40), Visible = false,
})
corner(shop, 17)
make("UISizeConstraint", "ShopConstraints", shop, {MinSize = Vector2.new(280, 280), MaxSize = Vector2.new(520, 520)})
make("TextLabel", "Heading", shop, {
    BackgroundTransparency = 1, Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(0.75, 0, 0, 36),
    Text = "LOJA DE COSMÉTICOS", TextColor3 = Color3.new(1,1,1),
    Font = Enum.Font.GothamBlack, TextScaled = true, TextXAlignment = Enum.TextXAlignment.Left,
})
local close = make("TextButton", "Close", shop, {
    AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8),
    Size = UDim2.new(0, 38, 0, 34), Text = "X", TextColor3 = Color3.new(1,1,1),
    BackgroundColor3 = Color3.fromRGB(185, 55, 70), Font = Enum.Font.GothamBlack, TextScaled = true,
})
corner(close, 8)
local list = make("ScrollingFrame", "Items", shop, {
    Position = UDim2.new(0, 12, 0, 54), Size = UDim2.new(1, -24, 1, -66),
    BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(), ScrollBarThickness = 5,
})
local layout = make("UIListLayout", "Layout", list, {Padding = UDim.new(0, 7), SortOrder = Enum.SortOrder.LayoutOrder})
shopButton.Activated:Connect(function() shop.Visible = not shop.Visible end)
close.Activated:Connect(function() shop.Visible = false end)

local function playSound(key: string)
    local soundId = Config.Sounds and Config.Sounds[key]
    if type(soundId) ~= "string" or soundId == "" then return end
    local sound = Instance.new("Sound")
    sound.Name = "DTF_" .. key
    sound.SoundId = soundId
    sound.Volume = 0.65
    sound.Parent = SoundService
    sound:Play()
    Debris:AddItem(sound, 6)
end

local noticeToken = 0
Notify.OnClientEvent:Connect(function(rawMessage)
    local message = tostring(rawMessage)
    local soundKey = string.match(message, "^%[SFX:(%w+)%]")
    if soundKey then
        playSound(soundKey)
        message = string.gsub(message, "^%[SFX:%w+%]%s*", "")
    end

    noticeToken += 1
    local current = noticeToken
    notice.Text = message
    notice.Visible = true
    notice.TextTransparency = 0
    notice.BackgroundTransparency = 0.08
    task.delay(3, function()
        if noticeToken ~= current then return end
        local tween = TweenService:Create(notice, TweenInfo.new(0.25), {
            TextTransparency = 1,
            BackgroundTransparency = 1,
        })
        tween:Play()
        tween.Completed:Wait()
        if noticeToken == current then notice.Visible = false end
    end)
end)

State.OnClientEvent:Connect(function(state)
    phase.Text = tostring(state.Phase or "") .. " • " .. tostring(state.Extra or "")
    local seconds = math.max(0, tonumber(state.Time) or 0)
    timer.Text = seconds > 0 and string.format("%02d:%02d", math.floor(seconds / 60), seconds % 60) or "--:--"
end)

local latest: any = nil
local function renderShop()
    if not latest then return end
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    for index, item in ipairs(latest.Shop or {}) do
        local owned = latest.Owned and latest.Owned[item.Id]
        local equipped = latest.Equipped == item.Id
        local label = item.Name .. " • " .. (equipped and "EQUIPADO" or owned and "EQUIPAR" or tostring(item.Price) .. " moedas")
        local button = make("TextButton", "Item_" .. item.Id, list, {
            Size = UDim2.new(1, -6, 0, 50),
            BackgroundColor3 = equipped and Color3.fromRGB(45, 135, 90) or Color3.fromRGB(43, 48, 70),
            Text = label, TextColor3 = Color3.new(1,1,1),
            Font = Enum.Font.GothamBold, TextScaled = true, LayoutOrder = index,
        }) :: TextButton
        corner(button, 9)
        button.Activated:Connect(function() Buy:FireServer(item.Id) end)
    end
    task.defer(function()
        list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 8)
    end)
end

DataEvent.OnClientEvent:Connect(function(data)
    latest = data
    stats.Text = "MOEDAS " .. tostring(data.Coins or 0) .. "  |  VITÓRIAS " .. tostring(data.Wins or 0)
    renderShop()
end)

RequestData:FireServer()

-- Etiquetas cosméticas/VIP no chat de texto moderno.
pcall(function()
    TextChatService.OnIncomingMessage = function(message: TextChatMessage)
        if not message.TextSource then return nil end
        local speaker = Players:GetPlayerByUserId(message.TextSource.UserId)
        if not speaker then return nil end
        local title = speaker:GetAttribute("DTF_Title")
        local isVip = speaker:GetAttribute("DTF_VIP") == true
        if (type(title) ~= "string" or title == "") and not isVip then return nil end
        local properties = Instance.new("TextChatMessageProperties")
        local prefix = isVip and '<font color="#FFD700">[VIP]</font> ' or ""
        if type(title) == "string" and title ~= "" and title ~= "VIP" then
            "prefix = prefix .. "[" .. title .. "] "
        end
        properties.PrefixText = prefix .. message.PrefixText
        return properties
    end
end)
