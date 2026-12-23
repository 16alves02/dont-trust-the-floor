--!strict
local Players=game:GetService("Players")
local RS=game:GetService("ReplicatedStorage")
local Config=require(RS.Shared.Config)
local remotes=RS:FindFirstChild("DTF_Remotes") or Instance.new("Folder")
remotes.Name="DTF_Remotes"; remotes.Parent=RS
local function remote(name)
    local r=remotes:FindFirstChild(name) or Instance.new("RemoteEvent")
    r.Name=name; r.Parent=remotes; return r
end
local State=remote("State"); local Notify=remote("Notify"); local DataEvent=remote("Data"); local Buy=remote("Buy")
local Data=require(script.Parent.DataService)
local Arena=require(script.Parent.ArenaService)
local alive={}; local active=false; local round=0; local purchaseAt={}
local function notify(player,msg) Notify:FireClient(player,msg) end
local function sync(player) local p=Data.Public(player); if p then DataEvent:FireClient(player,p) end end
local function publish(phase,time,extra)
    local count=0; for p,v in pairs(alive) do if v and p.Parent==Players then count+=1 end end
    State:FireAllClients({Phase=phase,Time=time,Round=round,Players=#Players:GetPlayers(),Alive=count,Extra=extra or ""})
end
local function alivePlayers()
    local list={}; for p,v in pairs(alive) do if v and p.Parent==Players then table.insert(list,p) end end; return list
end
local function eliminate(player,reason)
    if not active or not alive[player] then return end
    alive[player]=nil
    local h=player.Character and player.Character:FindFirstChildOfClass("Humanoid")
    if h then h.Health=0 end
    notify(player,reason or "Foste eliminado! Não confies no chão.")
end
local function markDanger(tile,color)
    Arena.Danger(tile,color)
    local params=OverlapParams.new(); params.FilterType=Enum.RaycastFilterType.Exclude
    for _,part in ipairs(workspace:GetPartBoundsInBox(tile.CFrame*CFrame.new(0,2.5,0),Vector3.new(tile.Size.X,6,tile.Size.Z),params)) do
        local model=part:FindFirstAncestorOfClass("Model")
        local p=model and Players:GetPlayerFromCharacter(model)
        if p and alive[p] then eliminate(p) end
    end
end
local function applyCosmetic(player)
    local profile=Data.Get(player); local char=player.Character
    if not profile or not char then return end
    for _,obj in ipairs(char:GetDescendants()) do if obj:GetAttribute("DTFCosmetic") then obj:Destroy() end end
    local item
    for _,candidate in ipairs(Config.Shop) do if candidate.Id==profile.Equipped and profile.Owned[candidate.Id] then item=candidate break end end
    if not item then return end
    local root=char:FindFirstChild("HumanoidRootPart")
    if item.Type=="Trail" and root then
        local a=Instance.new("Attachment"); a.Position=Vector3.new(0,.8,0); a:SetAttribute("DTFCosmetic",true); a.Parent=root
        local b=Instance.new("Attachment"); b.Position=Vector3.new(0,-.8,0); b:SetAttribute("DTFCosmetic",true); b.Parent=root
        local trail=Instance.new("Trail"); trail:SetAttribute("DTFCosmetic",true); trail.Attachment0=a; trail.Attachment1=b
        trail.Lifetime=.45; trail.Color=ColorSequence.new(item.Color); trail.Parent=root
    elseif item.Type=="Aura" then
        local h=Instance.new("Highlight"); h:SetAttribute("DTFCosmetic",true); h.FillColor=item.Color; h.OutlineColor=item.Color; h.FillTransparency=.72; h.Parent=char
    elseif item.Type=="Title" then
        local head=char:FindFirstChild("Head")
        if head then local gui=Instance.new("BillboardGui"); gui:SetAttribute("DTFCosmetic",true); gui.Size=UDim2.fromOffset(110,28); gui.StudsOffset=Vector3.new(0,2.7,0); gui.AlwaysOnTop=true; gui.Parent=head
            local label=Instance.new("TextLabel"); label.BackgroundTransparency=1; label.Size=UDim2.fromScale(1,1); label.Text="✦ PRO ✦"; label.TextColor3=item.Color; label.TextStrokeTransparency=.2; label.Font=Enum.Font.GothamBlack; label.TextScaled=true; label.Parent=gui
        end
    end
end
local function eventRandom()
    local tiles=Arena.GetTiles()
    local events={
        function()
            for _,t in ipairs(tiles) do if math.random()<.34 then markDanger(t) end end
            return "CHÃO VERMELHO — evita as plataformas vermelhas!"
        end,
        function()
            for _,t in ipairs(tiles) do if math.random()<.2 then markDanger(t); Arena.Drop(t) end end
            return "PLATAFORMAS A CAIR — mantém-te em movimento!"
        end,
        function()
            local positions={}
            for _,p in ipairs(alivePlayers()) do local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart"); if root then positions[p]=root.Position end end
            task.delay(4,function() for p,pos in pairs(positions) do local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart"); if alive[p] and root and (root.Position-pos).Magnitude>6 then eliminate(p,"Mexeste-te! Foste eliminado.") end end end)
            return "NÃO TE MEXAS — quatro segundos!"
        end,
        function()
            local affected={}
            task.delay(1.5,function()
                for _,t in ipairs(tiles) do if not t:GetAttribute("Dropping") then markDanger(t,Color3.fromRGB(155,65,255)); table.insert(affected,t) end end
                task.delay(4,function() for _,t in ipairs(affected) do Arena.Safe(t) end end)
            end)
            return "CHÃO TÓXICO — prepara-te para saltar!"
        end,
        function()
            for _,p in ipairs(alivePlayers()) do local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=25 end end
            task.delay(6,function() for _,p in ipairs(Players:GetPlayers()) do local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid"); if h then h.WalkSpeed=16 end end end)
            return "PISO TURBO — velocidade aumentada!"
        end,
        function()
            local unsafe={}
            for _,t in ipairs(tiles) do
                local safe=math.random()<.38
                if safe then t.Color=Color3.fromRGB(50,145,255); t:SetAttribute("Danger",false)
                else t.Color=Color3.fromRGB(255,125,65); table.insert(unsafe,t) end
            end
            task.delay(1.5,function() for _,t in ipairs(unsafe) do markDanger(t) end end)
            return "SÓ AZUL É SEGURO — encontra uma plataforma azul!"
        end,
        function()
            for _,p in ipairs(alivePlayers()) do local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid"); if h then h.UseJumpPower=true; h.JumpPower=90 end end
            task.delay(7,function() for _,p in ipairs(Players:GetPlayers()) do local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid"); if h then h.JumpPower=50 end end end)
            return "GRAVIDADE BAIXA — salta mais alto!"
        end,
        function()
            for _,t in ipairs(tiles) do if math.random()<.5 then markDanger(t); Arena.Drop(t) end end
            return "MEIO MAPA — metade das plataformas vai cair!"
        end,
        function()
            for _,p in ipairs(alivePlayers()) do local root=p.Character and p.Character:FindFirstChild("HumanoidRootPart"); if root then local delta=Config.ArenaOrigin-root.Position; if delta.Magnitude>1 then root.AssemblyLinearVelocity=delta.Unit*38+Vector3.new(0,12,0) end end end
            return "PUXÃO AO CENTRO — resiste à força!"
        end,
        function()
            for _,t in ipairs(tiles) do if math.random()<.28 then markDanger(t); task.spawn(function() for _=1,5 do if not t.Parent then break end; t.Position+=Vector3.new(0,.2,0); task.wait(.07); t.Position-=Vector3.new(0,.2,0); task.wait(.07) end end) end end
            return "TELHAS INSTÁVEIS — cuidado com o chão!"
        end
    }
    local ok,message=pcall(events[math.random(1,#events)])
    return ok and message or "Evento inesperado! Continua a sobreviver."
end
local function teleport(player,pos)
    local root=player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root then root.CFrame=CFrame.new(pos+Vector3.new(0,4,0)) end
end
local function buildLobby()
    local lobby=workspace:FindFirstChild("DTF_Lobby") or Instance.new("Folder"); lobby.Name="DTF_Lobby"; lobby.Parent=workspace
    if not lobby:FindFirstChild("Platform") then
        local p=Instance.new("Part"); p.Name="Platform"; p.Size=Vector3.new(100,2,70); p.Position=Vector3.new(0,0,Config.LobbyOrigin.Z); p.Anchored=true; p.Material=Enum.Material.Slate; p.Color=Color3.fromRGB(34,37,58); p.Parent=lobby
        local s=Instance.new("SpawnLocation"); s.Name="LobbySpawn"; s.Size=Vector3.new(8,1,8); s.Position=Config.LobbyOrigin; s.Anchored=true; s.Neutral=true; s.Transparency=1; s.Parent=lobby
    end
end
local function startRound()
    round+=1; active=true; table.clear(alive); Arena.Build()
    local participants=Players:GetPlayers()
    for i,p in ipairs(participants) do
        local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if h and h.Health>0 then alive[p]=true; local angle=i/#participants*math.pi*2; teleport(p,Config.ArenaOrigin+Vector3.new(math.cos(angle)*15,0,math.sin(angle)*15)) end
    end
    for _,tile in ipairs(Arena.GetTiles()) do tile.Touched:Connect(function(hit)
        if not active or not tile:GetAttribute("Danger") then return end
        local model=hit:FindFirstAncestorOfClass("Model"); local p=model and Players:GetPlayerFromCharacter(model)
        if p and alive[p] then eliminate(p) end
    end) end
    for n=3,1,-1 do publish("PREPARA-TE",n,"Não confies no chão"); task.wait(1) end
    local untilEvent=Config.EventInterval
    for seconds=Config.RoundDuration,1,-1 do
        if #alivePlayers()<=1 then break end
        publish("SOBREVIVE",seconds,"Sobrevive aos eventos")
        untilEvent-=1
        if untilEvent<=0 then
            untilEvent=Config.EventInterval
            local message=eventRandom()
            for _,p in ipairs(Players:GetPlayers()) do notify(p,message) end
            publish("EVENTO",0,message)
        end
        task.wait(1)
    end
    local survivors=alivePlayers()
    for _,p in ipairs(survivors) do
        Data.AddCoins(p,Config.SurvivalReward)
        if #survivors==1 then Data.AddCoins(p,Config.WinnerReward); Data.AddWin(p) end
        sync(p); notify(p,#survivors==1 and "VITÓRIA! Recebeste moedas extra." or "Sobreviveste! Recebeste moedas.")
    end
    active=false; publish("FIM DA RONDA",7,tostring(#survivors).." sobrevivente(s)"); task.wait(7)
    for _,p in ipairs(Players:GetPlayers()) do
        alive[p]=nil
        local h=p.Character and p.Character:FindFirstChildOfClass("Humanoid")
        if not h or h.Health<=0 then p:LoadCharacter() end
        task.defer(function() task.wait(.3); teleport(p,Config.LobbyOrigin) end)
        Data.Save(p)
    end
    Arena.Destroy()
end
Buy.OnServerEvent:Connect(function(player,id)
    if type(id)~="string" or #id>40 then return end
    local now=os.clock(); if purchaseAt[player] and now-purchaseAt[player]<.4 then return end; purchaseAt[player]=now
    local ok,result=Data.Buy(player,id)
    if ok then applyCosmetic(player); notify(player,tostring(result).." equipado!"); sync(player); Data.Save(player)
    else notify(player,tostring(result)) end
end)
local function onCharacter(player,char)
    local hum=char:WaitForChild("Humanoid",10)
    if hum then hum.Died:Connect(function() alive[player]=nil end) end
    task.wait(.2); applyCosmetic(player)
    if not active then teleport(player,Config.LobbyOrigin) end
end
Players.PlayerAdded:Connect(function(player)
    Data.Load(player); sync(player)
    player.CharacterAdded:Connect(function(char) onCharacter(player,char) end)
    if player.Character then task.spawn(onCharacter,player,player.Character) end
end)
Players.PlayerRemoving:Connect(function(player) Data.Release(player); alive[player]=nil; purchaseAt[player]=nil end)
for _,p in ipairs(Players:GetPlayers()) do task.spawn(function() Data.Load(p); sync(p) end) end
buildLobby()
task.spawn(function()
    while true do
        while #Players:GetPlayers()<Config.MinPlayers do publish("À ESPERA",0,"À espera de "..Config.MinPlayers.." jogadores"); task.wait(2) end
        for n=12,1,-1 do if #Players:GetPlayers()<Config.MinPlayers then break end; publish("INTERVALO",n,"A próxima ronda está quase a começar"); task.wait(1) end
        if #Players:GetPlayers()>=Config.MinPlayers then startRound() end
        task.wait(1)
    end
end)
task.spawn(function() while true do task.wait(60); for _,p in ipairs(Players:GetPlayers()) do Data.Save(p) end end end)
game:BindToClose(function() for _,p in ipairs(Players:GetPlayers()) do Data.Save(p) end; task.wait(2) end)