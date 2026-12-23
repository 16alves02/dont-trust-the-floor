--!strict
return table.freeze({
    DataStoreName = "DontTrustTheFloor_v2",
    MinPlayers = 4,
    MaxPlayers = 8,
    Intermission = 10,
    RoundDuration = 180,
    ResultsDuration = 10,
    LobbyOrigin = Vector3.new(0, 6, -150),
    CourseStart = Vector3.new(0, 10, 0),
    CheckpointPosition = Vector3.new(0, 13, 540),
    Shop = {
        {Id="trail_blue", Name="Rasto Azul", Price=150, Type="Trail", Color=Color3.fromRGB(65,170,255)},
        {Id="trail_pink", Name="Rasto Rosa", Price=250, Type="Trail", Color=Color3.fromRGB(255,90,190)},
        {Id="aura_gold", Name="Aura Dourada", Price=500, Type="Aura", Color=Color3.fromRGB(255,205,55)},
        {Id="title_pro", Name="Título PRO", Price=350, Type="Title", Color=Color3.fromRGB(255,220,80)},
        {Id="emote_laugh", Name="Riso Troll", Price=180, Type="Emote", Emote="laugh", Color=Color3.fromRGB(255,145,80)},
        {Id="emote_wave", Name="Aceno Provocador", Price=220, Type="Emote", Emote="wave", Color=Color3.fromRGB(120,235,190)},
    },
    PodiumRewards = {100, 60, 40},
    FinishReward = 20,
    ParticipationReward = 10,
    Sounds = {
        Alert = "rbxassetid://9113420771",
        Fall = "rbxassetid://138186576",
        Explosion = "rbxassetid://138186576",
        Victory = "rbxassetid://9119713951",
    },
})
