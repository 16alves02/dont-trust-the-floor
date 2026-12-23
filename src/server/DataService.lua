--!strict
local Players=game:GetService("Players")
local DSS=game:GetService("DataStoreService")
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Store=DSS:GetDataStore(Config.DataStoreName)
local Data={}
local profiles={}
local dirty={}
local loadedSuccessfully={}
local function clean(raw)
    local p={Coins=0,Wins=0,Owned={},Equipped=""}
    if type(raw)=="table" then
        p.Coins=math.max(0,math.floor(tonumber(raw.Coins) or 0))
        p.Wins=math.max(0,math.floor(tonumber(raw.Wins) or 0))
        if type(raw.Owned)=="table" then for id,v in pairs(raw.Owned) do if type(id)=="string" and v==true then p.Owned[id]=true end end end
        p.Equipped=type(raw.Equipped)=="string" and raw.Equipped or ""
    end
    return p
end
function Data.Load(player)
    local ok,result
    for attempt=1,4 do
        ok,result=pcall(function() return Store:GetAsync("p_"..player.UserId) end)
        if ok then break end
        task.wait(attempt*1.5)
    end
    profiles[player]=ok and clean(result) or clean(nil)
    loadedSuccessfully[player]=ok
    if not ok then player:SetAttribute("DataLoadFailed",true); warn("[Data] Load failed; writes disabled to prevent overwriting existing data",player.UserId,result) end
    return profiles[player]
end
function Data.Get(player) return profiles[player] end
function Data.Public(player)
    local p=profiles[player]
    if not p then return nil end
    return {Coins=p.Coins,Wins=p.Wins,Owned=p.Owned,Equipped=p.Equipped,Shop=Config.Shop}
end
function Data.AddCoins(player,amount)
    local p=profiles[player]; if not p then return end
    p.Coins=math.max(0,p.Coins+math.floor(amount)); dirty[player]=true
end
function Data.AddWin(player)
    local p=profiles[player]; if not p then return end
    p.Wins+=1; dirty[player]=true
end
function Data.Buy(player,id)
    local p=profiles[player]; if not p then return false,"Dados indisponíveis." end
    local item
    for _,candidate in ipairs(Config.Shop) do if candidate.Id==id then item=candidate break end end
    if not item then return false,"Item inválido." end
    if p.Owned[id] then p.Equipped=id
    else
        if p.Coins<item.Price then return false,"Moedas insuficientes." end
        p.Coins-=item.Price; p.Owned[id]=true; p.Equipped=id
    end
    dirty[player]=true
    return true,item.Name
end
function Data.Save(player)
    local p=profiles[player]; if not p or not dirty[player] then return true end
    if not loadedSuccessfully[player] then warn("[Data] Save blocked because load did not succeed",player.UserId); return false end
    local snapshot=clean(p)
    for attempt=1,5 do
        local ok,err=pcall(function()
            Store:UpdateAsync("p_"..player.UserId,function() return snapshot end)
        end)
        if ok then dirty[player]=nil; return true end
        warn("[Data] Save failed",player.UserId,attempt,err); task.wait(math.min(attempt*2,10))
    end
    return false
end
function Data.Release(player) Data.Save(player); profiles[player]=nil; dirty[player]=nil; loadedSuccessfully[player]=nil end
return Data