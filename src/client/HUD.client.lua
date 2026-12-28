--!strict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local TweenService=game:GetService("TweenService")
local player=Players.LocalPlayer
local remotes=RS:WaitForChild("DTF_Remotes")
local State=remotes:WaitForChild("State"); local Notify=remotes:WaitForChild("Notify")
local DataEvent=remotes:WaitForChild("Data"); local Buy=remotes:WaitForChild("Buy")
local gui=Instance.new("ScreenGui"); gui.Name="DTF_HUD"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true; gui.Parent=player:WaitForChild("PlayerGui")
local function make(class,name,parent,props)
    local o=Instance.new(class); o.Name=name
    for k,v in pairs(props) do (o :: any)[k]=v end
    o.Parent=parent; return o
end
local function round(o,r) make("UICorner","Corner",o,{CornerRadius=UDim.new(0,r)}) end
local top=make("Frame","Top",gui,{AnchorPoint=Vector2.new(.5,0),Position=UDim2.new(.5,0,0,14),Size=UDim2.new(.9,0,0,74),BackgroundColor3=Color3.fromRGB(20,22,35),BackgroundTransparency=.06}); round(top,15)
make("UIStroke","Stroke",top,{Color=Color3.fromRGB(75,180,255),Thickness=2})
make("TextLabel","Title",top,{BackgroundTransparency=1,Position=UDim2.new(0,14,0,6),Size=UDim2.new(.7,-14,0,27),Font=Enum.Font.GothamBlack,Text="DON'T TRUST THE FLOOR",TextColor3=Color3.new(1,1,1),TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left})
local phase=make("TextLabel","Phase",top,{BackgroundTransparency=1,Position=UDim2.new(0,14,0,38),Size=UDim2.new(.74,-14,0,25),Font=Enum.Font.GothamBold,Text="A ligar...",TextColor3=Color3.fromRGB(110,205,255),TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left})
local timer=make("TextLabel","Timer",top,{BackgroundTransparency=1,AnchorPoint=Vector2.new(1,.5),Position=UDim2.new(1,-12,.5,0),Size=UDim2.new(.18,0,.7,0),Font=Enum.Font.GothamBlack,Text="--",TextColor3=Color3.fromRGB(255,220,90),TextScaled=true})
local stats=make("TextLabel","Stats",gui,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(.98,0,0,100),Size=UDim2.new(0,180,0,36),BackgroundColor3=Color3.fromRGB(20,22,35),Text="MOEDAS 0 | VITÓRIAS 0",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextScaled=true}); round(stats,9)
local notice=make("TextLabel","Notice",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.78),Size=UDim2.new(.84,0,0,62),BackgroundColor3=Color3.fromRGB(25,25,42),Text="",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBlack,TextScaled=true,Visible=false}); round(notice,13)
local shopButton=make("TextButton","ShopButton",gui,{AnchorPoint=Vector2.new(1,1),Position=UDim2.new(.98,0,.97,0),Size=UDim2.new(0,125,0,46),BackgroundColor3=Color3.fromRGB(65,125,255),Text="LOJA",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBlack,TextScaled=true}); round(shopButton,12)
local shop=make("Frame","Shop",gui,{AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.new(.86,0,.62,0),BackgroundColor3=Color3.fromRGB(22,24,40),Visible=false}); round(shop,17)
make("TextLabel","Heading",shop,{BackgroundTransparency=1,Position=UDim2.new(0,14,0,8),Size=UDim2.new(.75,0,0,36),Text="LOJA DE COSMÉTICOS",TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBlack,TextScaled=true,TextXAlignment=Enum.TextXAlignment.Left})
local close=make("TextButton","Close",shop,{AnchorPoint=Vector2.new(1,0),Position=UDim2.new(1,-10,0,8),Size=UDim2.new(0,38,0,34),Text="X",TextColor3=Color3.new(1,1,1),BackgroundColor3=Color3.fromRGB(185,55,70),Font=Enum.Font.GothamBlack,TextScaled=true}); round(close,8)
local list=make("ScrollingFrame","Items",shop,{Position=UDim2.new(0,12,0,54),Size=UDim2.new(1,-24,1,-66),BackgroundTransparency=1,BorderSizePixel=0,CanvasSize=UDim2.new(),ScrollBarThickness=5})
local layout=make("UIListLayout","Layout",list,{Padding=UDim.new(0,7),SortOrder=Enum.SortOrder.LayoutOrder})
shopButton.Activated:Connect(function() shop.Visible=not shop.Visible end); close.Activated:Connect(function() shop.Visible=false end)
local token=0
Notify.OnClientEvent:Connect(function(message)
    token+=1; local current=token; notice.Text=tostring(message); notice.Visible=true; notice.TextTransparency=0; notice.BackgroundTransparency=.08
    task.delay(3,function() if token~=current then return end; local tw=TweenService:Create(notice,TweenInfo.new(.3),{TextTransparency=1,BackgroundTransparency=1}); tw:Play(); tw.Completed:Wait(); if token==current then notice.Visible=false end end)
end)
State.OnClientEvent:Connect(function(s) phase.Text=tostring(s.Phase or "").." • "..tostring(s.Extra or ""); timer.Text=(tonumber(s.Time) or 0)>0 and tostring(s.Time) or "--" end)
local latest=nil
local function render()
    if not latest then return end
    for _,c in ipairs(list:GetChildren()) do if c:IsA("TextButton") then c:Destroy() end end
    for i,item in ipairs(latest.Shop or {}) do
        local owned=latest.Owned and latest.Owned[item.Id]; local equipped=latest.Equipped==item.Id
        local label=item.Name.." • "..(equipped and "EQUIPADO" or owned and "EQUIPAR" or tostring(item.Price).." moedas")
        local b=make("TextButton","Item_"..item.Id,list,{Size=UDim2.new(1,-6,0,52),BackgroundColor3=equipped and Color3.fromRGB(45,135,90) or Color3.fromRGB(43,48,70),Text=label,TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamBold,TextScaled=true,LayoutOrder=i}); round(b,9)
        b.Activated:Connect(function() Buy:FireServer(item.Id) end)
    end
    task.defer(function() list.CanvasSize=UDim2.new(0,0,0,layout.AbsoluteContentSize.Y+8) end)
end
DataEvent.OnClientEvent:Connect(function(d) latest=d; stats.Text="MOEDAS "..tostring(d.Coins or 0).." | VITÓRIAS "..tostring(d.Wins or 0); render() end)