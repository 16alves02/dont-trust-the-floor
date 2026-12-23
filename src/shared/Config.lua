--!strict
return table.freeze({
    DataStoreName = "DontTrustYourFriend_v1",
    MinPlayers = 2,
    MaxPlayers = 8,
    Intermission = 10,
    Countdown = 3,
    RoundDuration = 100,
    LobbyOrigin = Vector3.new(0, 5, -120),
    CourseStart = Vector3.new(0, 12, 0),
    TrapCooldown = 12,
    TrapCharges = 2,
    TrapRadius = 27,
    TrapImpulse = 78,
    TrapShop = {
        {Id="trail_blue", Name="Rasto Azul", Price=150, Type="Trail", Color=Color3.fromRGB(65,170,255)},
        {Id="trail_pink", Name="Rasto Rosa", Price=250, Type="Trail", Color=Color3.fromRGB(255,90,190)},
        {Id="aura_gold", Name="Aura Dourada", Price=500, Type="Aura", Color=Color3.fromRGB(255,205,55)},
        {Id="title_pro", Name="Título PRO", Price=350, Type="Title", Color=Color3.fromRGB(255,220,80)}
    },
    Shop = {
        {Id="trail_blue", Name="Rasto Azul", Price=150, Type="Trail", Color=Color3.fromRGB(65,170,255)},
        {Id="trail_pink", Name="Rasto Rosa", Price=250, Type="Trail", Color=Color3.fromRGB(255,90,190)},
        {Id="aura_gold", Name="Aura Dourada", Price=500, Type="Aura", Color=Color3.fromRGB(255,205,55)},
        {Id="title_pro", Name="Título PRO", Price=350, Type="Title", Color=Color3.fromRGB(255,220,80)}
    },
    SurvivalReward = 10,
    WinnerReward = 40,
})
