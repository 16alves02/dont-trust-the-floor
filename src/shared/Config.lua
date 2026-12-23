--!strict
return table.freeze({
    DataStoreName = "DontTrustTheFloor_v2",
    MinPlayers = 2,
    Intermission = 12,
    RoundDuration = 50,
    EventInterval = 7,
    GridSize = 7,
    TileSize = 12,
    ArenaOrigin = Vector3.new(0, 18, 0),
    LobbyOrigin = Vector3.new(0, 5, -110),
    SurvivalReward = 15,
    WinnerReward = 50,
    Shop = {
        {Id="trail_blue", Name="Rasto Azul", Price=150, Type="Trail", Color=Color3.fromRGB(65,170,255)},
        {Id="trail_pink", Name="Rasto Rosa", Price=250, Type="Trail", Color=Color3.fromRGB(255,90,190)},
        {Id="aura_gold", Name="Aura Dourada", Price=500, Type="Aura", Color=Color3.fromRGB(255,205,55)},
        {Id="title_pro", Name="Título PRO", Price=350, Type="Title", Color=Color3.fromRGB(255,220,80)}
    }
})