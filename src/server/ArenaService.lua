--!strict
local Config=require(game:GetService("ReplicatedStorage").Shared.Config)
local Arena={}
local folder=nil
local tiles={}
local pendingDrops={}
local activeTweens={}
function Arena.Build()
    Arena.Destroy()
    folder=Instance.new("Folder"); folder.Name="DTF_Arena"; folder.Parent=workspace
    table.clear(tiles)
    local half=(Config.GridSize-1)/2
    for x=0,Config.GridSize-1 do for z=0,Config.GridSize-1 do
        local pos=Config.ArenaOrigin+Vector3.new((x-half)*Config.TileSize,0,(z-half)*Config.TileSize)
        local tile=Instance.new("Part"); tile.Name="Tile_"..x.."_"..z
        tile.Size=Vector3.new(Config.TileSize-.35,2,Config.TileSize-.35); tile.CFrame=CFrame.new(pos)
        tile.Anchored=true; tile.Color=Color3.fromRGB(65,155,225); tile.Material=Enum.Material.SmoothPlastic
        tile:SetAttribute("Danger",false); tile:SetAttribute("BaseColor",tile.Color); tile.Parent=folder
        table.insert(tiles,tile)
    end end
    local base=Instance.new("Part"); base.Name="VoidBase"; base.Size=Vector3.new(130,2,130)
    base.CFrame=CFrame.new(Config.ArenaOrigin-Vector3.new(0,22,0)); base.Anchored=true
    base.Color=Color3.fromRGB(18,20,32); base.Parent=folder
    return tiles
end
function Arena.GetTiles() return tiles end
function Arena.Danger(tile,color)
    if not tile.Parent then return end
    tile:SetAttribute("Danger",true); tile.Color=color or Color3.fromRGB(255,60,70); tile.Material=Enum.Material.Neon
end
function Arena.Safe(tile)
    if not tile.Parent or tile:GetAttribute("Dropping") then return end
    tile:SetAttribute("Danger",false); tile:SetAttribute("DangerReason",nil); tile.Color=tile:GetAttribute("BaseColor"); tile.Material=Enum.Material.SmoothPlastic
end
function Arena.Drop(tile)
    if not tile.Parent or tile:GetAttribute("Dropping") then return end
    tile:SetAttribute("Dropping",true)
    Arena.Danger(tile)

    local thread
    thread=task.delay(1,function()
        pendingDrops[thread]=nil
        if not tile.Parent then return end

        local tween=game:GetService("TweenService"):Create(
            tile,
            TweenInfo.new(.5),
            {Position=tile.Position-Vector3.new(0,25,0),Transparency=1}
        )
        activeTweens[tile]=tween
        tween:Play()
        tween.Completed:Wait()

        if activeTweens[tile]==tween then activeTweens[tile]=nil end
        if tile.Parent then tile.CanCollide=false end
    end)
    pendingDrops[thread]=true
end
function Arena.Destroy()
    for thread in pairs(pendingDrops) do
        pcall(task.cancel,thread)
    end
    table.clear(pendingDrops)

    for tile,tween in pairs(activeTweens) do
        pcall(function() tween:Cancel() end)
        activeTweens[tile]=nil
    end

    if folder then folder:Destroy() end
    folder=nil
    table.clear(tiles)
end
return Arena