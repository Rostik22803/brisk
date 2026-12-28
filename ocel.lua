-- Ocel-Hub v3.0 | Mobile (Delta) Noir Monochrome Edition
-- Grounded in dump: Scripts_78470747221715 (2).rbxlx

local env = (getgenv and getgenv()) or _G
if type(env.__OCEL_HUB_UNLOAD) == "function" then
    pcall(env.__OCEL_HUB_UNLOAD)
end

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local VirtualUser = game:GetService("VirtualUser")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- ============================================================================
-- STATE & CONFIG
-- ============================================================================
local Config = {
    -- Combat / Rage
    SilentAim = true,
    SilentNoSpread = false,
    HitboxMagnet = true,
    ShowAimSnapline = true,
    CameraAimbot = false,
    MeleeAura = false,
    AutoSwingMelee = false,
    FarmAura = false,       -- Hammer redirects to nearest Tree/Ore in SpawnedHarvestables
    AutoSwingFarm = false,
    Triggerbot = false,

    -- Hitbox Expander
    HitboxExpander = false,
    HitboxSize = 6,
    HitboxTransparency = 0.78,
    HitboxPart = "Head",

    -- Targeting & Ballistics
    TargetMode = "Players", -- "Players" | "Sentinels" | "Both"
    AimPart = "Head",       -- "Head" | "HumanoidRootPart" | "Closest"
    AimFOV = 185,
    ShowFOV = true,
    AimSmooth = 4,
    WallCheck = true,
    TeamCheck = true,
    IgnoreAdminInvis = true,
    BulletPrediction = true,
    BulletDropComp = true,
    MeleeRange = 16,

    -- Weapon & Melee Mods
    NoRecoil = false,
    NoSpread = false,
    InstantADS = false,
    ForceAuto = false,
    RapidFire = false,
    FireRateMult = 1.25,
    FastReload = false,
    NoBulletDropLocal = false,
    FastMelee = false,
    MeleeSpeedMult = 1.4,

    -- Visuals / Player ESP
    EspEnabled = true,
    EspBoxes = true,
    EspBoxStyle = "Corner", -- "Corner" | "Full"
    EspSkeleton = true,
    EspJointDots = true,
    EspHeadDot = true,
    EspHealth = true,
    EspNames = true,
    EspWeapon = true,
    EspShowGear = true,
    EspDistance = true,
    EspTracers = false,
    EspChams = false,
    OffscreenArrows = true,
    EspTeamCheck = true,
    EspMaxDist = 1200,

    -- Tracers / HUD / Radar
    BulletTracers = true,
    EnemyTracers = true,
    ImpactMarkers = true,
    TracerLifetime = 0.9,
    TracerWidth = 0.12,
    HitLogs = true,
    CustomHitSound = true,
    CustomCrosshair = false,
    TargetHUD = true,
    RadarEnabled = true,
    RadarRange = 250,
    AdminAlert = true,
    TurretAlert = true,

    -- Camera / 3rd Person / Freecam
    ThirdPerson = false,
    ThirdPersonDist = 10,
    ThirdPersonOffsetX = 2.0,
    ThirdPersonOffsetY = 0.7,
    CustomFOVEnabled = false,
    CustomFOV = 90,
    NoCameraBob = true,
    Freecam = false,
    FreecamSpeed = 55,

    -- World ESP
    WorldLootBoxes = false,
    WorldDroppedItems = false,
    WorldContainers = false,
    WorldOres = false,
    WorldSentinels = false,
    WorldHelicopters = false,
    WorldFurnaces = false,
    WorldDeployables = false,
    WorldFlags = false,
    WorldMaxDist = 650,

    -- Movement (anti-rubberband tuned)
    SpeedEnabled = false,
    SpeedValue = 21.5,       -- <=22 avoids non-stim rubberband
    SpeedMode = "Velocity",  -- "Velocity" | "Pulse" | "WalkSpeed" | "CFrame"
    SlideBoost = false,
    SlideBoostMult = 1.35,
    NoDaze = true,
    Bhop = false,
    InfJump = false,
    LowGravity = false,
    FlyEnabled = false,
    FlySpeed = 26,
    Noclip = false,
    AntiAimMode = "Off",     -- "Off" | "Spin" | "Jitter" | "Random"
    AntiAimSpeed = 40,
    FallClamp = false,

    -- Survival & Environment
    AutoBandage = false,
    AutoBandageHP = 55,
    AutoRespawn = false,
    AutoPickup = false,
    InstantPrompts = false,
    Fullbright = false,
    CustomTimeEnabled = false,
    TimeOfDay = 14,
    NoFog = false,
    NoGrass = false,
    AntiAFK = true,
    QuickBarEnabled = true,
}

local State = {
    Unloaded = false,
    MenuOpen = true,
    ActiveTab = "COMBAT",
    Connections = {},
    PlayerEsp = {},
    ChamsMap = {},
    WorldTracked = {},
    WorldPool = {},
    ArrowPool = {},
    RadarDots = {},
    OriginalWeapons = {},
    OriginalArms = {},
    OriginalHitboxes = {},
    OriginalCollision = {},
    OriginalLighting = nil,
    OriginalPrompts = {},
    LastTriggerShot = 0,
    LastMeleeSwing = 0,
    LastBandageTry = 0,
    LastRespawnTry = 0,
    LastPickupTry = 0,
    LastCrosshairHit = 0,
    SpinAngle = 0,
    PulseTick = 0,
    CurrentTarget = nil,
    HookedShots = 0,
    HookModeLabel = "NONE",
    InHook = false,
    LastSpreadShot = 0,
    LastSpreadSeq = -1,
    LastSpreadDeg = 0,
    CurrentSpreadAccum = 0,
    FreecamCFrame = nil,
    PrevCameraType = nil,
}

local function addConn(sig, fn)
    local conn = sig:Connect(fn)
    table.insert(State.Connections, conn)
    return conn
end

-- ============================================================================
-- EXECUTOR CAPABILITIES & GUI PARENT
-- ============================================================================
local function getGuiParent()
    if type(gethui) == "function" then
        local ok, res = pcall(gethui)
        if ok and typeof(res) == "Instance" then
            return res
        end
    end
    local okCore, core = pcall(function()
        return game:GetService("CoreGui")
    end)
    if okCore and typeof(core) == "Instance" then
        return core
    end
    return LocalPlayer:WaitForChild("PlayerGui")
end

local hasHookMetamethod = (type(hookmetamethod) == "function")
local hasHookFunction = (type(hookfunction) == "function")
local hasGetNamecallMethod = (type(getnamecallmethod) == "function")
local hasSetNamecallMethod = (type(setnamecallmethod) == "function")
local hasSetHiddenProp = (type(sethiddenproperty) == "function")
local hasFirePrompt = (type(fireproximityprompt) == "function")

local rawFireServer = nil
do
    local okTmp, tmp = pcall(function()
        return Instance.new("RemoteEvent")
    end)
    if okTmp and tmp then
        rawFireServer = tmp.FireServer
        pcall(function() tmp:Destroy() end)
    end
end

-- ============================================================================
-- GAME HELPERS (MEASURED FROM DUMP)
-- ============================================================================
local TEAM_ATTRS = { "TeamId", "ClanId", "TeamID", "ClanID" }

local function isFriendlyPlayer(plr)
    if not plr or plr == LocalPlayer then
        return true
    end
    if not Config.TeamCheck then
        return false
    end
    if LocalPlayer.Team ~= nil and plr.Team == LocalPlayer.Team then
        return true
    end
    for _, attr in ipairs(TEAM_ATTRS) do
        local a = LocalPlayer:GetAttribute(attr)
        local b = plr:GetAttribute(attr)
        if a ~= nil and b ~= nil and tostring(a) ~= "" and tostring(a) == tostring(b) then
            return true
        end
    end
    return false
end

local function isAdminInvisible(plr)
    return plr and plr:GetAttribute("AdminInvisible") == true
end

local function isPlayerAdmin(plr)
    return plr and (
        plr:GetAttribute("IsGameAdmin") == true
        or plr:GetAttribute("AdminInvisible") == true
        or plr:GetAttribute("AdminFreecamAuthorized") == true
    )
end

local function isIgnoredForBullets(inst)
    if not inst then
        return true
    end
    if inst:IsA("BasePart") and inst.Transparency >= 0.92 and not inst.CanCollide then
        return true
    end
    if inst.Name == "ClientBullet_Local" then
        return true
    end
    local cur = inst
    while cur and cur ~= workspace do
        if CollectionService:HasTag(cur, "IgnoreBullets")
            or cur:GetAttribute("IgnoreBullets") == true
            or cur.Name == "SafeZones"
            or cur.Name == "DeepHavenSafeZone" then
            return true
        end
        cur = cur.Parent
    end
    return false
end

local function getEquippedTool()
    local char = LocalPlayer.Character
    if not char then
        return nil
    end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Tool") then
            return child
        end
    end
    return nil
end

local function getToolSettingsModule(tool)
    if not tool then
        return nil
    end
    local tierRaw = tonumber(tool:GetAttribute("WeaponTier")) or 1
    local tier = math.clamp(math.floor(tierRaw), 1, 3)
    return tool:FindFirstChild("Settings" .. tostring(tier))
        or tool:FindFirstChild("Settings1")
        or tool:FindFirstChild("Settings")
end

local function snapshotOriginalWeapon(mod, tbl)
    if State.OriginalWeapons[mod] then
        return State.OriginalWeapons[mod]
    end
    local snap = {
        RecoilYawMult = tbl.RecoilYawMult,
        RecoilPitchMult = tbl.RecoilPitchMult,
        RecoilStrength = tbl.RecoilStrength,
        RecoilImpulseMultiplier = tbl.RecoilImpulseMultiplier,
        HipSpreadDegrees = tbl.HipSpreadDegrees,
        ADSSpreadDegrees = tbl.ADSSpreadDegrees,
        HipSpreadIncreasePerShot = tbl.HipSpreadIncreasePerShot,
        ADSSpreadIncreasePerShot = tbl.ADSSpreadIncreasePerShot,
        SpreadIncreasePerShot = tbl.SpreadIncreasePerShot,
        SpreadRecoveryPerSec = tbl.SpreadRecoveryPerSec,
        SpreadMaxDegrees = tbl.SpreadMaxDegrees,
        ADSTime = tbl.ADSTime,
        FireMode = tbl.FireMode,
        AvailableFireModes = tbl.AvailableFireModes,
        FireRateRPM = tbl.FireRateRPM,
        SemiFireRateRPM = tbl.SemiFireRateRPM,
        ReloadTime = tbl.ReloadTime,
        BulletDrop = tbl.BulletDrop,
        BulletSpeed = tbl.BulletSpeed,
        BulletGravityMult = tbl.BulletGravityMult,
        BulletDropStartDistance = tbl.BulletDropStartDistance,
        BulletDropStartFraction = tbl.BulletDropStartFraction,
        MaxDistance = tbl.MaxDistance,
        MeleeRPM = tbl.MeleeRPM,
    }
    State.OriginalWeapons[mod] = snap
    return snap
end

local function applyModsToModule(mod, tbl, isMelee)
    local orig = snapshotOriginalWeapon(mod, tbl)

    if isMelee then
        if Config.FastMelee and type(orig.MeleeRPM) == "number" then
            tbl.MeleeRPM = orig.MeleeRPM * Config.MeleeSpeedMult
        else
            tbl.MeleeRPM = orig.MeleeRPM
        end
        return tbl, orig
    end

    if Config.NoRecoil then
        tbl.RecoilYawMult = 0
        tbl.RecoilPitchMult = 0
        if tbl.RecoilStrength ~= nil then tbl.RecoilStrength = 0 end
        if tbl.RecoilImpulseMultiplier ~= nil then tbl.RecoilImpulseMultiplier = 0 end
    else
        tbl.RecoilYawMult = orig.RecoilYawMult
        tbl.RecoilPitchMult = orig.RecoilPitchMult
        tbl.RecoilStrength = orig.RecoilStrength
        tbl.RecoilImpulseMultiplier = orig.RecoilImpulseMultiplier
    end

    if Config.NoSpread then
        tbl.HipSpreadDegrees = 0
        tbl.ADSSpreadDegrees = 0
        tbl.HipSpreadIncreasePerShot = 0
        tbl.ADSSpreadIncreasePerShot = 0
        if tbl.SpreadIncreasePerShot ~= nil then tbl.SpreadIncreasePerShot = 0 end
        tbl.SpreadMaxDegrees = 0
    else
        tbl.HipSpreadDegrees = orig.HipSpreadDegrees
        tbl.ADSSpreadDegrees = orig.ADSSpreadDegrees
        tbl.HipSpreadIncreasePerShot = orig.HipSpreadIncreasePerShot
        tbl.ADSSpreadIncreasePerShot = orig.ADSSpreadIncreasePerShot
        tbl.SpreadIncreasePerShot = orig.SpreadIncreasePerShot
        tbl.SpreadMaxDegrees = orig.SpreadMaxDegrees
    end

    if Config.InstantADS then
        tbl.ADSTime = 0.01
    else
        tbl.ADSTime = orig.ADSTime
    end

    if Config.ForceAuto then
        tbl.FireMode = "Auto"
        tbl.AvailableFireModes = { "Auto", "Semi", "Burst" }
    else
        tbl.FireMode = orig.FireMode
        tbl.AvailableFireModes = orig.AvailableFireModes
    end

    if Config.RapidFire then
        if type(orig.FireRateRPM) == "number" then
            tbl.FireRateRPM = orig.FireRateRPM * Config.FireRateMult
        end
        if type(orig.SemiFireRateRPM) == "number" then
            tbl.SemiFireRateRPM = orig.SemiFireRateRPM * Config.FireRateMult
        end
    else
        tbl.FireRateRPM = orig.FireRateRPM
        tbl.SemiFireRateRPM = orig.SemiFireRateRPM
    end

    if Config.FastReload and type(orig.ReloadTime) == "number" then
        tbl.ReloadTime = 0.05
    else
        tbl.ReloadTime = orig.ReloadTime
    end

    if Config.NoBulletDropLocal then
        tbl.BulletDrop = false
    else
        tbl.BulletDrop = orig.BulletDrop
    end

    return tbl, orig
end

local function applyWeaponModsToTool(tool)
    if not tool then return nil, nil end
    local isGun = tool:FindFirstChild("ClientGun") ~= nil
    local isMelee = tool:FindFirstChild("HammerClient") ~= nil
    if not isGun and not isMelee then
        return nil, nil
    end
    local mod = getToolSettingsModule(tool)
    if not mod or not mod:IsA("ModuleScript") then
        return nil, nil
    end
    local ok, tbl = pcall(require, mod)
    if not ok or type(tbl) ~= "table" then
        return nil, nil
    end
    return applyModsToModule(mod, tbl, isMelee)
end

local function syncAllCachedWeapons()
    for mod in pairs(State.OriginalWeapons) do
        local parentTool = mod.Parent
        local isMelee = parentTool and (parentTool:FindFirstChild("HammerClient") ~= nil) or false
        local ok, tbl = pcall(require, mod)
        if ok and type(tbl) == "table" then
            applyModsToModule(mod, tbl, isMelee)
        end
    end
end

local function restoreAllWeapons()
    for mod, orig in pairs(State.OriginalWeapons) do
        local ok, tbl = pcall(require, mod)
        if ok and type(tbl) == "table" then
            for k, v in pairs(orig) do
                tbl[k] = v
            end
        end
    end
end

-- ============================================================================
-- 3D BULLET TRACERS & IMPACT MARKERS
-- ============================================================================
local function spawn3DTracer(startPos, endPos, isEnemy)
    if typeof(startPos) ~= "Vector3" or typeof(endPos) ~= "Vector3" then
        return
    end
    if (endPos - startPos).Magnitude < 0.2 then
        return
    end

    local holder = Instance.new("Folder")
    holder.Name = "OcelTracer"
    holder.Parent = workspace.Terrain

    local a0 = Instance.new("Attachment")
    a0.WorldPosition = startPos
    a0.Parent = workspace.Terrain

    local a1 = Instance.new("Attachment")
    a1.WorldPosition = endPos
    a1.Parent = workspace.Terrain

    local beam = Instance.new("Beam")
    beam.Attachment0 = a0
    beam.Attachment1 = a1
    beam.FaceCamera = true
    beam.LightEmission = 1
    beam.LightInfluence = 0
    beam.Width0 = isEnemy and (Config.TracerWidth * 0.75) or Config.TracerWidth
    beam.Width1 = isEnemy and (Config.TracerWidth * 0.45) or (Config.TracerWidth * 0.65)
    beam.Color = isEnemy
        and ColorSequence.new(Color3.fromRGB(165, 165, 175), Color3.fromRGB(100, 100, 110))
        or ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(210, 210, 220))
    beam.Transparency = NumberSequence.new(isEnemy and 0.35 or 0.05)
    beam.Parent = holder

    local impactPart = nil
    if not isEnemy and Config.ImpactMarkers then
        impactPart = Instance.new("Part")
        impactPart.Name = "OcelImpact"
        impactPart.Anchored = true
        impactPart.CanCollide = false
        impactPart.CanQuery = false
        impactPart.CanTouch = false
        impactPart.Material = Enum.Material.Neon
        impactPart.Color = Color3.fromRGB(255, 255, 255)
        impactPart.Size = Vector3.new(0.32, 0.32, 0.32)
        impactPart.CFrame = CFrame.new(endPos) * CFrame.Angles(0.6, 0.8, 0.4)
        impactPart.Transparency = 0.15
        impactPart.Parent = workspace.Terrain
    end

    local life = math.max(Config.TracerLifetime, 0.15)
    local startT = os.clock()
    local conn
    conn = RunService.RenderStepped:Connect(function()
        if State.Unloaded then
            conn:Disconnect()
            pcall(function() a0:Destroy() end)
            pcall(function() a1:Destroy() end)
            pcall(function() holder:Destroy() end)
            if impactPart then pcall(function() impactPart:Destroy() end) end
            return
        end
        local alpha = (os.clock() - startT) / life
        if alpha >= 1 then
            conn:Disconnect()
            pcall(function() a0:Destroy() end)
            pcall(function() a1:Destroy() end)
            pcall(function() holder:Destroy() end)
            if impactPart then pcall(function() impactPart:Destroy() end) end
            return
        end
        local baseTrans = isEnemy and 0.35 or 0.05
        local t = baseTrans + (1 - baseTrans) * (alpha * alpha)
        beam.Transparency = NumberSequence.new(math.clamp(t, 0, 1))
        if impactPart then
            impactPart.Transparency = math.clamp(0.15 + 0.85 * alpha, 0, 1)
        end
    end)
end

local function raycastBulletVisualEnd(origin, dirUnit, maxDist)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local excl = {}
    if LocalPlayer.Character then table.insert(excl, LocalPlayer.Character) end
    if Camera then table.insert(excl, Camera) end
    params.FilterDescendantsInstances = excl
    params.IgnoreWater = true

    local res = workspace:Raycast(origin, dirUnit * (maxDist or 600), params)
    if res then
        return res.Position
    end
    return origin + dirUnit * math.min(maxDist or 600, 350)
end

do
    local tracerRep = ReplicatedStorage:FindFirstChild("GunTracerReplicate")
    if tracerRep and tracerRep:IsA("RemoteEvent") then
        addConn(tracerRep.OnClientEvent, function(shooter, startPos, endPos)
            if State.Unloaded or not Config.EnemyTracers then
                return
            end
            if shooter ~= LocalPlayer and typeof(startPos) == "Vector3" and typeof(endPos) == "Vector3" then
                spawn3DTracer(startPos, endPos, true)
            end
        end)
    end
end

-- ============================================================================
-- TARGETING, MAGNET & BALLISTIC SOLVER
-- ============================================================================
local function hasLineOfSight(origin, targetPos, targetModel)
    if not Config.WallCheck then
        return true
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Exclude
    local exclude = {}
    if LocalPlayer.Character then table.insert(exclude, LocalPlayer.Character) end
    if Camera then table.insert(exclude, Camera) end
    params.FilterDescendantsInstances = exclude
    params.IgnoreWater = true

    local dir = targetPos - origin
    for _ = 1, 8 do
        local res = workspace:Raycast(origin, dir, params)
        if not res then
            return true
        end
        if targetModel and res.Instance:IsDescendantOf(targetModel) then
            return true
        end
        if isIgnoredForBullets(res.Instance) then
            params:AddToFilter(res.Instance)
        else
            return false
        end
    end
    return false
end

local function getCharacterPart(char, preferred)
    if not char then
        return nil
    end
    if preferred == "Closest" and Camera then
        local center = Camera.ViewportSize * 0.5
        local bestPart = nil
        local bestDist = math.huge
        for _, name in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
            local p = char:FindFirstChild(name)
            if p and p:IsA("BasePart") then
                local sp, onScreen = Camera:WorldToViewportPoint(p.Position)
                if onScreen and sp.Z > 0 then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPart = p
                    end
                end
            end
        end
        if bestPart then return bestPart end
    end
    return char:FindFirstChild(preferred)
        or char:FindFirstChild("Head")
        or char:FindFirstChild("Torso")
        or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("HumanoidRootPart")
end

local function getSentinelTargetPart(model)
    if not model or not model:IsDescendantOf(workspace) then
        return nil, nil
    end
    if model:GetAttribute("SentinelDead") == true then
        return nil, nil
    end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if hum then
        if hum.Health <= 0 then
            return nil, nil
        end
        return getCharacterPart(model, Config.AimPart), nil
    end
    local bodyBox = model:FindFirstChild("BodyHitBox", true)
    for _, prefix in ipairs({ "FL", "FR", "BL", "BR" }) do
        local hp = tonumber(model:GetAttribute(prefix .. "PropHealth")) or 0
        if hp > 0 then
            local propPart = model:FindFirstChild(prefix .. "PropHitBox", true)
            if propPart and propPart:IsA("BasePart") then
                local dronePose = (bodyBox and bodyBox:IsA("BasePart")) and { model = model, pose = bodyBox.CFrame } or nil
                return propPart, dronePose
            end
        end
    end
    if bodyBox and bodyBox:IsA("BasePart") then
        return bodyBox, { model = model, pose = bodyBox.CFrame }
    end
    return nil, nil
end

local function getBestAimTarget(fovOverride)
    Camera = workspace.CurrentCamera
    if not Camera then
        return nil
    end
    local vp = Camera.ViewportSize
    local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
    local camPos = Camera.CFrame.Position
    local maxFov = fovOverride or Config.AimFOV

    local best = nil
    local bestScore = maxFov

    local function consider(playerObj, model, part, velPart, dronePose)
        if not part or not part:IsA("BasePart") then
            return
        end
        local sp, onScreen = Camera:WorldToViewportPoint(part.Position)
        if not onScreen or sp.Z <= 0 then
            return
        end
        local screenDist = (Vector2.new(sp.X, sp.Y) - center).Magnitude
        if screenDist > bestScore then
            return
        end
        if not hasLineOfSight(camPos, part.Position, model) then
            return
        end
        bestScore = screenDist
        local vel = (velPart and velPart:IsA("BasePart")) and velPart.AssemblyLinearVelocity or part.AssemblyLinearVelocity
        best = {
            Player = playerObj,
            Model = model,
            Part = part,
            Velocity = vel,
            DronePose = dronePose,
            ScreenDist = screenDist,
            WorldDist = (part.Position - camPos).Magnitude,
            ScreenPos = Vector2.new(sp.X, sp.Y),
        }
    end

    if Config.TargetMode == "Players" or Config.TargetMode == "Both" then
        for _, plr in ipairs(Players:GetPlayers()) do
            if isFriendlyPlayer(plr) then
                continue
            end
            if Config.IgnoreAdminInvis and isAdminInvisible(plr) then
                continue
            end
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if char and hum and hum.Health > 0 then
                local part = getCharacterPart(char, Config.AimPart)
                local hrp = char:FindFirstChild("HumanoidRootPart")
                consider(plr, char, part, hrp or part, nil)
            end
        end
    end

    if Config.TargetMode == "Sentinels" or Config.TargetMode == "Both" then
        for _, model in ipairs(CollectionService:GetTagged("BriskRuntimeSentinel")) do
            if model:IsA("Model") then
                local part, dronePose = getSentinelTargetPart(model)
                if part then
                    local velPart = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("BodyHitBox", true) or part
                    consider(nil, model, part, velPart, dronePose)
                end
            end
        end
    end

    return best
end

local function findMagnetExpandedHitTarget(origin, dirUnit)
    if not (Config.HitboxExpander and Config.HitboxMagnet) then
        return nil
    end
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    local list = {}
    for part in pairs(State.OriginalHitboxes) do
        if part and part.Parent then
            table.insert(list, part)
        end
    end
    if #list == 0 then
        return nil
    end
    params.FilterDescendantsInstances = list
    local res = workspace:Raycast(origin, dirUnit * 900, params)
    if res and res.Instance then
        local char = res.Instance:FindFirstAncestorOfClass("Model")
        local plr = char and Players:GetPlayerFromCharacter(char)
        if char and plr and not isFriendlyPlayer(plr) then
            local part = getCharacterPart(char, Config.AimPart)
            local hrp = char:FindFirstChild("HumanoidRootPart")
            if part then
                return {
                    Player = plr,
                    Model = char,
                    Part = part,
                    Velocity = (hrp and hrp.AssemblyLinearVelocity) or part.AssemblyLinearVelocity,
                    DronePose = nil,
                }
            end
        end
    end
    return nil
end

local function computeBallisticAimPoint(origin, target, tool)
    local targetPos = target.Part.Position
    local targetVel = target.Velocity or Vector3.zero

    local mod = getToolSettingsModule(tool)
    local orig = mod and State.OriginalWeapons[mod]
    if not orig and mod then
        local ok, tbl = pcall(require, mod)
        if ok and type(tbl) == "table" then
            orig = snapshotOriginalWeapon(mod, tbl)
        end
    end

    if not orig then
        return targetPos
    end

    local speed = tonumber(orig.BulletSpeed)
    if not speed or speed <= 0 then
        return targetPos
    end

    local maxDist = tonumber(orig.MaxDistance) or 600
    if tool and (tool:GetAttribute("LoadedAmmoItemId") == "ExploAmmo_556" or tool:GetAttribute("AmmoItemId") == "ExploAmmo_556") then
        maxDist = maxDist * 0.5
    end

    local predicted = targetPos
    local t = (targetPos - origin).Magnitude / speed

    if Config.BulletPrediction then
        for _ = 1, 3 do
            predicted = targetPos + targetVel * t
            t = (predicted - origin).Magnitude / speed
        end
    end

    if Config.BulletDropComp and orig.BulletDrop == true then
        local gravMult = tonumber(orig.BulletGravityMult) or 1
        local dropStartDist = orig.BulletDropStartDistance
        if type(dropStartDist) ~= "number" then
            local frac = tonumber(orig.BulletDropStartFraction) or 0
            if frac > 1 then frac = frac / 100 end
            dropStartDist = maxDist * math.clamp(frac, 0, 1)
        end
        local dropStartTime = math.clamp(dropStartDist, 0, maxDist) / math.max(speed, 1)
        local dropTime = math.max(0, t - dropStartTime)
        local dropY = 0.5 * (workspace.Gravity * gravMult) * (dropTime * dropTime)
        predicted = predicted + Vector3.new(0, dropY, 0)
    end

    return predicted
end

local function computeSpreadOffsetForDir(dirUnit, spreadSeed, shotSeq, spreadDeg)
    if type(spreadDeg) ~= "number" or spreadDeg <= 0 then
        return Vector3.zero
    end
    local tanAngle = math.tan(math.rad(spreadDeg))
    local s1 = math.floor(tonumber(spreadSeed) or 1)
    local s2 = math.floor(tonumber(shotSeq) or 0)
    local seedVal = (s1 + s2 * 48271 + 12820163) % 2147483647
    local rng = Random.new(seedVal <= 0 and 1 or seedVal)
    local r1 = rng:NextNumber()
    local r2 = rng:NextNumber()
    local radius = math.sqrt(r1) * tanAngle
    local angle = r2 * 6.283185307179586

    local u = dirUnit.Unit
    local upDot = u:Dot(Vector3.new(0, 1, 0))
    local right = u:Cross(math.abs(upDot) > 0.95 and Vector3.new(1, 0, 0) or Vector3.new(0, 1, 0)).Unit
    local up = right:Cross(u).Unit
    return right * (math.cos(angle) * radius) + up * (math.sin(angle) * radius)
end

local function invertServerSpread(desiredDirUnit, tool, shotSeq, serverTime, isADS)
    if not Config.SilentNoSpread or not tool then
        return desiredDirUnit
    end
    local spreadSeed = tool:GetAttribute("GunSpreadSeed")
    if type(spreadSeed) ~= "number" then
        return desiredDirUnit
    end
    local mod = getToolSettingsModule(tool)
    local orig = mod and State.OriginalWeapons[mod]
    if not orig then
        return desiredDirUnit
    end

    if State.LastSpreadSeq ~= shotSeq then
        local baseDeg = isADS and (orig.ADSSpreadDegrees or orig.HipSpreadDegrees or 0) or (orig.HipSpreadDegrees or 0)
        local rec = orig.SpreadRecoveryPerSec or 0
        local dt = (State.LastSpreadShot > 0) and math.max(0, serverTime - State.LastSpreadShot) or 999
        local cur = baseDeg
        if rec > 0 then
            cur = math.max(baseDeg, State.CurrentSpreadAccum - rec * dt)
        end
        local inc = isADS and (orig.ADSSpreadIncreasePerShot or orig.SpreadIncreasePerShot or 0)
            or (orig.HipSpreadIncreasePerShot or orig.SpreadIncreasePerShot or 0)
        local maxDeg = orig.SpreadMaxDegrees or cur
        State.CurrentSpreadAccum = math.min(maxDeg, cur + inc)
        State.LastSpreadShot = serverTime
        State.LastSpreadSeq = shotSeq
        State.LastSpreadDeg = cur
    end

    local spreadDeg = State.LastSpreadDeg or 0
    local u = desiredDirUnit.Unit
    for _ = 1, 2 do
        local off = computeSpreadOffsetForDir(u, spreadSeed, shotSeq, spreadDeg)
        u = (desiredDirUnit.Unit - off).Unit
    end
    return u
end

local function getBestMeleeTarget(origin)
    local bestDist = Config.MeleeRange
    local bestPos = nil

    for _, plr in ipairs(Players:GetPlayers()) do
        if not isFriendlyPlayer(plr) and not (Config.IgnoreAdminInvis and isAdminInvisible(plr)) then
            local char = plr.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            local part = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
            if hum and hum.Health > 0 and part then
                local d = (part.Position - origin).Magnitude
                if d < bestDist then
                    bestDist = d
                    bestPos = part.Position
                end
            end
        end
    end

    if not bestPos then
        for _, model in ipairs(CollectionService:GetTagged("BriskRuntimeSentinel")) do
            if model:IsA("Model") then
                local part = getSentinelTargetPart(model)
                if part then
                    local d = (part.Position - origin).Magnitude
                    if d < bestDist then
                        bestDist = d
                        bestPos = part.Position
                    end
                end
            end
        end
    end

    return bestPos
end

local function getBestHarvestablePos(origin, maxRange)
    local folder = workspace:FindFirstChild("SpawnedHarvestables")
    if not folder then
        return nil
    end
    local bestDist = maxRange or 12
    local bestPos = nil
    for _, item in ipairs(folder:GetChildren()) do
        local part = nil
        if item:IsA("BasePart") then
            part = item
        elseif item:IsA("Model") then
            part = item:FindFirstChild("Trunk") or item.PrimaryPart or item:FindFirstChildWhichIsA("BasePart")
        end
        if part then
            local d = (part.Position - origin).Magnitude
            if d < bestDist then
                bestDist = d
                bestPos = part.Position
            end
        end
    end
    return bestPos
end

-- ============================================================================
-- TRIPLE-LAYER SILENT AIM & MELEE/FARM HOOKS
-- ============================================================================
local cscOk, CSC = pcall(function()
    return require(ReplicatedStorage:WaitForChild("ClientSettingsConfig", 10))
end)
local origGetDroneAimDirection = (cscOk and type(CSC) == "table") and CSC.GetDroneAimDirection or nil

if cscOk and type(CSC) == "table" and type(origGetDroneAimDirection) == "function" then
    State.HookModeLabel = "CSC"
    CSC.GetDroneAimDirection = function(plr, origin, dir, isADS)
        if not State.Unloaded and (Config.SilentAim or (Config.HitboxExpander and Config.HitboxMagnet)) then
            local target = nil
            if Config.SilentAim then
                target = getBestAimTarget(Config.AimFOV)
            end
            if not target and Config.HitboxExpander and Config.HitboxMagnet and typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
                target = findMagnetExpandedHitTarget(origin, dir)
            end
            if target and target.Part then
                local tool = getEquippedTool()
                local aimPoint = computeBallisticAimPoint(origin, target, tool)
                local delta = aimPoint - origin
                if delta.Magnitude > 0.01 then
                    local newDir = delta.Unit
                    local nextSeq = (tool and (tonumber(tool:GetAttribute("ClientShotSequence")) or 0) + 1) or 1
                    newDir = invertServerSpread(newDir, tool, nextSeq, workspace:GetServerTimeNow(), isADS == true)
                    if State.HookModeLabel == "CSC" then
                        State.HookedShots = State.HookedShots + 1
                        if Config.BulletTracers then
                            local endPos = raycastBulletVisualEnd(origin, newDir, 700)
                            task.defer(function()
                                spawn3DTracer(origin, endPos, false)
                            end)
                        end
                    end
                    return newDir, target.Part
                end
            end
        end
        return origGetDroneAimDirection(plr, origin, dir, isADS)
    end
end

local function handleRemoteIntercept(self, args)
    if State.Unloaded or State.InHook then
        return false
    end
    if typeof(self) ~= "Instance" or self.ClassName ~= "RemoteEvent" then
        return false
    end

    if self.Name == "GunFire" then
        local muzzlePos = args[1]
        local origin = args[2]
        local dir = args[3]
        if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
            local redirected = false
            local finalDir = dir

            if Config.SilentAim or (Config.HitboxExpander and Config.HitboxMagnet) then
                local okT, target = pcall(function()
                    local t = Config.SilentAim and getBestAimTarget(Config.AimFOV) or nil
                    if not t and Config.HitboxExpander and Config.HitboxMagnet then
                        t = findMagnetExpandedHitTarget(origin, dir)
                    end
                    return t
                end)
                if okT and target and target.Part then
                    local tool = getEquippedTool()
                    local aimPoint = computeBallisticAimPoint(origin, target, tool)
                    local delta = aimPoint - origin
                    if delta.Magnitude > 0.01 then
                        finalDir = invertServerSpread(delta.Unit, tool, args[8] or 1, args[5] or workspace:GetServerTimeNow(), args[6] == true)
                        args[3] = finalDir
                        args[9] = target.DronePose or nil
                        redirected = true
                        State.HookedShots = State.HookedShots + 1
                    end
                end
            end

            if Config.BulletTracers then
                local startPos = typeof(muzzlePos) == "Vector3" and muzzlePos or origin
                local traceDir = finalDir.Unit
                task.defer(function()
                    local endPos = raycastBulletVisualEnd(origin, traceDir, 700)
                    spawn3DTracer(startPos, endPos, false)
                end)
            end

            return redirected
        end
    elseif self.Name == "HammerMeleeRemote" then
        local origin = args[2]
        local dir = args[3]
        if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" then
            local char = LocalPlayer.Character
            local head = char and char:FindFirstChild("Head")
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            local bodyEye = head and head.Position or (hrp and (hrp.Position + Vector3.new(0, 1.5, 0))) or origin

            local modified = false
            if Config.ThirdPerson and (bodyEye - origin).Magnitude > 2.5 then
                local worldHit = raycastBulletVisualEnd(origin, dir.Unit, 22)
                args[2] = bodyEye
                local d = worldHit - bodyEye
                if d.Magnitude > 0.05 then
                    args[3] = d.Unit
                end
                origin = bodyEye
                modified = true
            end

            if Config.MeleeAura then
                local okM, bestPos = pcall(getBestMeleeTarget, origin)
                if okM and bestPos then
                    local delta = bestPos - origin
                    if delta.Magnitude > 0.01 then
                        args[3] = delta.Unit
                        State.HookedShots = State.HookedShots + 1
                        return true
                    end
                end
            end

            if Config.FarmAura then
                local okF, farmPos = pcall(getBestHarvestablePos, bodyEye, 11)
                if okF and farmPos then
                    args[2] = bodyEye
                    local delta = farmPos - bodyEye
                    if delta.Magnitude > 0.01 then
                        args[3] = delta.Unit
                        State.HookedShots = State.HookedShots + 1
                        return true
                    end
                end
            end

            return modified
        end
    end
    return false
end

local oldNamecall = nil
if hasHookMetamethod and hasGetNamecallMethod then
    local okHook, prev = pcall(function()
        return hookmetamethod(game, "__namecall", function(self, ...)
            if State.Unloaded or State.InHook then
                return oldNamecall(self, ...)
            end
            local method = getnamecallmethod()
            if method == "FireServer" and typeof(self) == "Instance" and self.ClassName == "RemoteEvent" then
                local rName = self.Name
                if rName == "GunFire" or rName == "HammerMeleeRemote" then
                    local argc = select("#", ...)
                    local args = { ... }
                    pcall(handleRemoteIntercept, self, args)
                    if type(rawFireServer) == "function" then
                        State.InHook = true
                        local okCall, r1, r2 = pcall(rawFireServer, self, table.unpack(args, 1, argc))
                        State.InHook = false
                        if okCall then
                            return r1, r2
                        end
                    end
                    if hasSetNamecallMethod then
                        setnamecallmethod("FireServer")
                    end
                    return oldNamecall(self, table.unpack(args, 1, argc))
                end
            end
            return oldNamecall(self, ...)
        end)
    end)
    if okHook then
        oldNamecall = prev
        State.HookModeLabel = (State.HookModeLabel == "CSC") and "CSC+NC" or "NC"
    end
elseif hasHookFunction and type(rawFireServer) == "function" then
    local oldFire
    local okF = pcall(function()
        oldFire = hookfunction(rawFireServer, function(self, ...)
            if not State.Unloaded and not State.InHook and typeof(self) == "Instance" and self.ClassName == "RemoteEvent" then
                local rName = self.Name
                if rName == "GunFire" or rName == "HammerMeleeRemote" then
                    local argc = select("#", ...)
                    local args = { ... }
                    pcall(handleRemoteIntercept, self, args)
                    State.InHook = true
                    local okCall, r1, r2 = pcall(oldFire, self, table.unpack(args, 1, argc))
                    State.InHook = false
                    if okCall then
                        return r1, r2
                    end
                end
            end
            return oldFire(self, ...)
        end)
    end)
    if okF and oldFire then
        rawFireServer = oldFire
        State.HookModeLabel = (State.HookModeLabel == "CSC") and "CSC+HF" or "HF"
    end
end

-- ============================================================================
-- HITBOX EXPANDER
-- ============================================================================
local function restoreHitbox(part)
    local orig = State.OriginalHitboxes[part]
    if orig and part and part.Parent then
        part.Size = orig.Size
        part.Transparency = orig.Transparency
        part.CanCollide = orig.CanCollide
        part.Massless = orig.Massless
    end
    State.OriginalHitboxes[part] = nil
end

local function restoreAllHitboxes()
    local list = {}
    for part in pairs(State.OriginalHitboxes) do
        table.insert(list, part)
    end
    for _, part in ipairs(list) do
        restoreHitbox(part)
    end
end

local function updateHitboxes()
    if not Config.HitboxExpander then
        if next(State.OriginalHitboxes) ~= nil then
            restoreAllHitboxes()
        end
        return
    end

    local activeParts = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        if isFriendlyPlayer(plr) or (Config.IgnoreAdminInvis and isAdminInvisible(plr)) then
            continue
        end
        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if char and hum and hum.Health > 0 then
            local part = char:FindFirstChild(Config.HitboxPart) or char:FindFirstChild("HumanoidRootPart")
            if part and part:IsA("BasePart") then
                activeParts[part] = true
                if not State.OriginalHitboxes[part] then
                    State.OriginalHitboxes[part] = {
                        Size = part.Size,
                        Transparency = part.Transparency,
                        CanCollide = part.CanCollide,
                        Massless = part.Massless,
                    }
                end
                local s = Config.HitboxSize
                part.Size = Vector3.new(s, s, s)
                part.Transparency = Config.HitboxTransparency
                part.CanCollide = false
                part.Massless = true
            end
        end
    end

    for part in pairs(State.OriginalHitboxes) do
        if not activeParts[part] or not part.Parent then
            restoreHitbox(part)
        end
    end
end

-- ============================================================================
-- MONOCHROME OVERLAY (FOV, SNAPLINE, CROSSHAIR, TARGET HUD, HIT LOGS, RADAR, ESP)
-- ============================================================================
local GuiParent = getGuiParent()
local OverlayGui = Instance.new("ScreenGui")
OverlayGui.Name = "OcelHub_Overlay"
OverlayGui.IgnoreGuiInset = true
OverlayGui.ResetOnSpawn = false
OverlayGui.DisplayOrder = 999990
OverlayGui.Parent = GuiParent

local FovFrame = Instance.new("Frame")
FovFrame.Name = "FovCircle"
FovFrame.AnchorPoint = Vector2.new(0.5, 0.5)
FovFrame.Position = UDim2.fromScale(0.5, 0.5)
FovFrame.BackgroundTransparency = 1
FovFrame.Visible = false
FovFrame.Parent = OverlayGui

local FovCorner = Instance.new("UICorner")
FovCorner.CornerRadius = UDim.new(1, 0)
FovCorner.Parent = FovFrame

local FovStroke = Instance.new("UIStroke")
FovStroke.Color = Color3.fromRGB(255, 255, 255)
FovStroke.Thickness = 1.2
FovStroke.Transparency = 0.28
FovStroke.Parent = FovFrame

local function makeLineFrame(parent, thickness)
    local f = Instance.new("Frame")
    f.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    f.BorderSizePixel = 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Visible = false
    f.Parent = parent
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(0, 0, 0)
    st.Thickness = 0.7
    st.Transparency = 0.45
    st.Parent = f
    f:SetAttribute("T", thickness or 1.2)
    return f
end

local function setLine2D(f, p1, p2)
    local d = p2 - p1
    local len = d.Magnitude
    if len < 1 then
        f.Visible = false
        return
    end
    f.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
    f.Size = UDim2.fromOffset(len, f:GetAttribute("T") or 1.2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
    f.Visible = true
end

local AimSnapline = makeLineFrame(OverlayGui, 1.0)
AimSnapline.BackgroundTransparency = 0.35

-- Custom Monochrome Crosshair
local CrosshairHolder = Instance.new("Frame")
CrosshairHolder.AnchorPoint = Vector2.new(0.5, 0.5)
CrosshairHolder.Position = UDim2.fromScale(0.5, 0.5)
CrosshairHolder.Size = UDim2.fromOffset(32, 32)
CrosshairHolder.BackgroundTransparency = 1
CrosshairHolder.Visible = false
CrosshairHolder.Parent = OverlayGui

local function makeCrosshairArm(x, y, w, h)
    local arm = Instance.new("Frame")
    arm.AnchorPoint = Vector2.new(0.5, 0.5)
    arm.Position = UDim2.new(0.5, x, 0.5, y)
    arm.Size = UDim2.fromOffset(w, h)
    arm.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    arm.BorderSizePixel = 0
    arm.Parent = CrosshairHolder
    local st = Instance.new("UIStroke")
    st.Color = Color3.fromRGB(0, 0, 0)
    st.Thickness = 1
    st.Parent = arm
    return arm
end
local chTop = makeCrosshairArm(0, -7, 2, 7)
local chBot = makeCrosshairArm(0, 7, 2, 7)
local chLeft = makeCrosshairArm(-7, 0, 7, 2)
local chRight = makeCrosshairArm(7, 0, 7, 2)
makeCrosshairArm(0, 0, 2, 2)

-- Admin Alert Banner
local AdminBanner = Instance.new("TextLabel")
AdminBanner.AnchorPoint = Vector2.new(0.5, 0)
AdminBanner.Position = UDim2.new(0.5, 0, 0, 42)
AdminBanner.Size = UDim2.fromOffset(280, 20)
AdminBanner.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
AdminBanner.BackgroundTransparency = 0.15
AdminBanner.Font = Enum.Font.Code
AdminBanner.TextSize = 11
AdminBanner.TextColor3 = Color3.fromRGB(255, 255, 255)
AdminBanner.Visible = false
AdminBanner.Parent = OverlayGui
do
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 4) c.Parent = AdminBanner
    local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(255, 255, 255) s.Thickness = 1 s.Parent = AdminBanner
end

-- Hit Logs Stack
local HitLogHolder = Instance.new("Frame")
HitLogHolder.AnchorPoint = Vector2.new(0.5, 0)
HitLogHolder.Position = UDim2.new(0.5, 0, 0, 66)
HitLogHolder.Size = UDim2.fromOffset(290, 140)
HitLogHolder.BackgroundTransparency = 1
HitLogHolder.Parent = OverlayGui

local hlLayout = Instance.new("UIListLayout")
hlLayout.Padding = UDim.new(0, 3)
hlLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
hlLayout.Parent = HitLogHolder

local function pushHitLog(text, accentWhite)
    if not Config.HitLogs or State.Unloaded then
        return
    end
    local toast = Instance.new("TextLabel")
    toast.Size = UDim2.new(1, 0, 0, 20)
    toast.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
    toast.BackgroundTransparency = 0.2
    toast.Font = Enum.Font.Code
    toast.TextSize = 11
    toast.TextColor3 = accentWhite and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(210, 210, 216)
    toast.Text = text
    toast.Parent = HitLogHolder
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 4) c.Parent = toast
    local s = Instance.new("UIStroke")
    s.Color = accentWhite and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(70, 70, 80)
    s.Thickness = 1
    s.Parent = toast

    task.delay(2.4, function()
        if toast and toast.Parent then
            local tw = TweenService:Create(toast, TweenInfo.new(0.35), { TextTransparency = 1, BackgroundTransparency = 1 })
            tw:Play()
            tw.Completed:Wait()
            if toast then toast:Destroy() end
        end
    end)
end

do
    local hmRemote = ReplicatedStorage:FindFirstChild("HitMarkerEvent")
    if hmRemote and hmRemote:IsA("RemoteEvent") then
        local hitSnd = Instance.new("Sound")
        hitSnd.Name = "OcelHitSound"
        hitSnd.SoundId = "rbxassetid://4817809188"
        hitSnd.Volume = 0.65
        hitSnd.Parent = OverlayGui

        addConn(hmRemote.OnClientEvent, function(p1, p2, p3, p4, _, _, _, p8)
            if State.Unloaded then return end
            State.LastCrosshairHit = os.clock()

            local pos = nil
            local isHead = false
            local isKill = (p3 == true)
            local hitPart = p4
            if type(p1) == "table" and #p1 > 0 then
                local first = p1[1]
                pos = first[1]
                isHead = first[2] == true
                hitPart = first[3]
            elseif typeof(p1) == "Vector3" then
                pos = p1
                isHead = (p2 == true)
            end

            if Config.CustomHitSound then
                hitSnd.PlaybackSpeed = isKill and 1.35 or (isHead and 1.18 or 0.95)
                pcall(function() hitSnd:Play() end)
            end

            if not Config.HitLogs then return end

            local targetName = "Target"
            if typeof(hitPart) == "Instance" then
                local mdl = hitPart:FindFirstAncestorOfClass("Model")
                if mdl then
                    local plr = Players:GetPlayerFromCharacter(mdl)
                    targetName = plr and plr.Name or mdl.Name
                end
            end

            local distStr = ""
            if typeof(pos) == "Vector3" and Camera then
                distStr = string.format(" | %dm", math.floor((pos - Camera.CFrame.Position).Magnitude))
            end

            if isKill then
                pushHitLog(string.format("[x] KILL -> %s%s", targetName, distStr), true)
            elseif p8 == "Break" then
                pushHitLog(string.format("[!] SHIELD BREAK -> %s%s", targetName, distStr), true)
            elseif isHead then
                pushHitLog(string.format("[+] HEADSHOT -> %s%s", targetName, distStr), true)
            else
                pushHitLog(string.format("[+] HIT -> %s%s", targetName, distStr), false)
            end
        end)
    end
end

-- Monochrome 2D Radar
local RadarFrame = Instance.new("Frame")
RadarFrame.Name = "OcelRadar"
RadarFrame.Size = UDim2.fromOffset(112, 112)
RadarFrame.Position = UDim2.new(1, -126, 0, 52)
RadarFrame.BackgroundColor3 = Color3.fromRGB(9, 9, 11)
RadarFrame.BackgroundTransparency = 0.18
RadarFrame.Visible = false
RadarFrame.Parent = OverlayGui
do
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(1, 0) c.Parent = RadarFrame
    local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(255, 255, 255) s.Thickness = 1.1 s.Transparency = 0.3 s.Parent = RadarFrame
    local crossH = Instance.new("Frame")
    crossH.Size = UDim2.new(1, 0, 0, 1) crossH.Position = UDim2.fromScale(0, 0.5)
    crossH.BackgroundColor3 = Color3.fromRGB(55, 55, 65) crossH.BorderSizePixel = 0 crossH.Parent = RadarFrame
    local crossV = Instance.new("Frame")
    crossV.Size = UDim2.new(0, 1, 1, 0) crossV.Position = UDim2.fromScale(0.5, 0)
    crossV.BackgroundColor3 = Color3.fromRGB(55, 55, 65) crossV.BorderSizePixel = 0 crossV.Parent = RadarFrame
    local me = Instance.new("Frame")
    me.Size = UDim2.fromOffset(5, 5) me.AnchorPoint = Vector2.new(0.5, 0.5) me.Position = UDim2.fromScale(0.5, 0.5)
    me.BackgroundColor3 = Color3.fromRGB(255, 255, 255) me.BorderSizePixel = 0 me.Parent = RadarFrame
    local mc = Instance.new("UICorner") mc.CornerRadius = UDim.new(1, 0) mc.Parent = me
end

for i = 1, 32 do
    local dot = Instance.new("Frame")
    dot.Size = UDim2.fromOffset(5, 5)
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    dot.BorderSizePixel = 0
    dot.Visible = false
    dot.Parent = RadarFrame
    local dc = Instance.new("UICorner") dc.CornerRadius = UDim.new(1, 0) dc.Parent = dot
    local ds = Instance.new("UIStroke") ds.Color = Color3.fromRGB(0, 0, 0) ds.Thickness = 0.8 ds.Parent = dot
    State.RadarDots[i] = dot
end

-- Target HUD Card
local TargetHud = Instance.new("Frame")
TargetHud.Name = "TargetHUD"
TargetHud.AnchorPoint = Vector2.new(0.5, 0)
TargetHud.Position = UDim2.new(0.5, 0, 0.72, 0)
TargetHud.Size = UDim2.fromOffset(210, 46)
TargetHud.BackgroundColor3 = Color3.fromRGB(10, 10, 13)
TargetHud.BackgroundTransparency = 0.14
TargetHud.Visible = false
TargetHud.Parent = OverlayGui
do
    local c = Instance.new("UICorner") c.CornerRadius = UDim.new(0, 6) c.Parent = TargetHud
    local s = Instance.new("UIStroke") s.Color = Color3.fromRGB(255, 255, 255) s.Thickness = 1 s.Transparency = 0.25 s.Parent = TargetHud
end

local thName = Instance.new("TextLabel")
thName.BackgroundTransparency = 1
thName.Position = UDim2.fromOffset(8, 3)
thName.Size = UDim2.new(1, -16, 0, 16)
thName.Font = Enum.Font.GothamBold
thName.TextSize = 11
thName.TextColor3 = Color3.fromRGB(255, 255, 255)
thName.TextXAlignment = Enum.TextXAlignment.Left
thName.Parent = TargetHud

local thMeta = Instance.new("TextLabel")
thMeta.BackgroundTransparency = 1
thMeta.Position = UDim2.fromOffset(8, 19)
thMeta.Size = UDim2.new(1, -16, 0, 14)
thMeta.Font = Enum.Font.Code
thMeta.TextSize = 10
thMeta.TextColor3 = Color3.fromRGB(185, 185, 195)
thMeta.TextXAlignment = Enum.TextXAlignment.Left
thMeta.Parent = TargetHud

local thBarBg = Instance.new("Frame")
thBarBg.Position = UDim2.new(0, 8, 1, -8)
thBarBg.Size = UDim2.new(1, -16, 0, 4)
thBarBg.BackgroundColor3 = Color3.fromRGB(32, 32, 38)
thBarBg.BorderSizePixel = 0
thBarBg.Parent = TargetHud

local thBarFill = Instance.new("Frame")
thBarFill.Size = UDim2.fromScale(1, 1)
thBarFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
thBarFill.BorderSizePixel = 0
thBarFill.Parent = thBarBg

local EspFolder = Instance.new("Folder")
EspFolder.Name = "PlayerESP"
EspFolder.Parent = OverlayGui

local WorldFolder = Instance.new("Folder")
WorldFolder.Name = "WorldESP"
WorldFolder.Parent = OverlayGui

for i = 1, 60 do
    local lbl = Instance.new("TextLabel")
    lbl.Name = "W_" .. i
    lbl.BackgroundTransparency = 1
    lbl.Size = UDim2.fromOffset(180, 18)
    lbl.AnchorPoint = Vector2.new(0.5, 0.5)
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 11
    lbl.TextColor3 = Color3.fromRGB(245, 245, 245)
    lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    lbl.TextStrokeTransparency = 0.15
    lbl.Visible = false
    lbl.Parent = WorldFolder
    State.WorldPool[i] = lbl
end

for i = 1, 20 do
    local arrow = Instance.new("TextLabel")
    arrow.Name = "Arr_" .. i
    arrow.BackgroundTransparency = 1
    arrow.Size = UDim2.fromOffset(18, 18)
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Font = Enum.Font.GothamBold
    arrow.TextSize = 14
    arrow.TextColor3 = Color3.fromRGB(255, 255, 255)
    arrow.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    arrow.TextStrokeTransparency = 0.2
    arrow.Text = "▲"
    arrow.Visible = false
    arrow.Parent = OverlayGui
    State.ArrowPool[i] = arrow
end

-- R15 anatomical bone pairs (14 segments with elbows & knees)
local R15_BONES = {
    { "Head", "UpperTorso" },
    { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" },
    { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" },
    { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" },
    { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" },
    { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" },
    { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" },
    { "RightLowerLeg", "RightFoot" },
}

-- Compute anatomical R6 joint points (neck, shoulders, elbows, hands, pelvis, hips, knees, feet)
local function getR6SkeletonSegments(char)
    local head = char:FindFirstChild("Head")
    local torso = char:FindFirstChild("Torso")
    if not (head and torso and head:IsA("BasePart") and torso:IsA("BasePart")) then
        return nil, nil
    end

    local tcf = torso.CFrame
    local neck = tcf:PointToWorldSpace(Vector3.new(0, 0.9, 0))
    local pelvis = tcf:PointToWorldSpace(Vector3.new(0, -0.85, 0))
    local lShoulder = tcf:PointToWorldSpace(Vector3.new(-1.35, 0.65, 0))
    local rShoulder = tcf:PointToWorldSpace(Vector3.new(1.35, 0.65, 0))
    local lHip = tcf:PointToWorldSpace(Vector3.new(-0.5, -0.95, 0))
    local rHip = tcf:PointToWorldSpace(Vector3.new(0.5, -0.95, 0))

    local segs = {
        { head.Position, neck },
        { neck, pelvis },
        { neck, lShoulder },
        { neck, rShoulder },
        { pelvis, lHip },
        { pelvis, rHip },
    }
    local joints = {}

    local la = char:FindFirstChild("Left Arm")
    if la and la:IsA("BasePart") then
        local elbow = la.Position
        local hand = la.CFrame:PointToWorldSpace(Vector3.new(0, -0.85, 0))
        table.insert(segs, { lShoulder, elbow })
        table.insert(segs, { elbow, hand })
        table.insert(joints, elbow)
    end
    local ra = char:FindFirstChild("Right Arm")
    if ra and ra:IsA("BasePart") then
        local elbow = ra.Position
        local hand = ra.CFrame:PointToWorldSpace(Vector3.new(0, -0.85, 0))
        table.insert(segs, { rShoulder, elbow })
        table.insert(segs, { elbow, hand })
        table.insert(joints, elbow)
    end
    local ll = char:FindFirstChild("Left Leg")
    if ll and ll:IsA("BasePart") then
        local knee = ll.Position
        local foot = ll.CFrame:PointToWorldSpace(Vector3.new(0, -0.9, 0))
        table.insert(segs, { lHip, knee })
        table.insert(segs, { knee, foot })
        table.insert(joints, knee)
    end
    local rl = char:FindFirstChild("Right Leg")
    if rl and rl:IsA("BasePart") then
        local knee = rl.Position
        local foot = rl.CFrame:PointToWorldSpace(Vector3.new(0, -0.9, 0))
        table.insert(segs, { rHip, knee })
        table.insert(segs, { knee, foot })
        table.insert(joints, knee)
    end

    return segs, joints
end

local function createPlayerEspEntry(plr)
    local holder = Instance.new("Folder")
    holder.Name = "P_" .. plr.UserId
    holder.Parent = EspFolder

    local fullBox = Instance.new("Frame")
    fullBox.BackgroundTransparency = 1
    fullBox.BorderSizePixel = 0
    fullBox.Visible = false
    fullBox.Parent = holder
    local fullStroke = Instance.new("UIStroke")
    fullStroke.Color = Color3.fromRGB(255, 255, 255)
    fullStroke.Thickness = 1.2
    fullStroke.Parent = fullBox

    local corners = {}
    for i = 1, 8 do
        local c = Instance.new("Frame")
        c.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        c.BorderSizePixel = 0
        c.Visible = false
        c.Parent = holder
        local cs = Instance.new("UIStroke")
        cs.Color = Color3.fromRGB(0, 0, 0)
        cs.Thickness = 0.7
        cs.Transparency = 0.4
        cs.Parent = c
        corners[i] = c
    end

    local skel = {}
    for i = 1, 14 do
        skel[i] = makeLineFrame(holder, 1.15)
    end

    local jointDots = {}
    for i = 1, 4 do
        local jd = Instance.new("Frame")
        jd.AnchorPoint = Vector2.new(0.5, 0.5)
        jd.Size = UDim2.fromOffset(3, 3)
        jd.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
        jd.BorderSizePixel = 0
        jd.Visible = false
        jd.Parent = holder
        local jc = Instance.new("UICorner")
        jc.CornerRadius = UDim.new(1, 0)
        jc.Parent = jd
        jointDots[i] = jd
    end

    local headDot = Instance.new("Frame")
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.Size = UDim2.fromOffset(5, 5)
    headDot.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    headDot.BorderSizePixel = 0
    headDot.Visible = false
    headDot.Parent = holder
    local hdc = Instance.new("UICorner")
    hdc.CornerRadius = UDim.new(1, 0)
    hdc.Parent = headDot

    local hpBg = Instance.new("Frame")
    hpBg.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
    hpBg.BorderSizePixel = 0
    hpBg.Visible = false
    hpBg.Parent = holder

    local hpFill = Instance.new("Frame")
    hpFill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
    hpFill.BorderSizePixel = 0
    hpFill.AnchorPoint = Vector2.new(0, 1)
    hpFill.Position = UDim2.fromScale(0, 1)
    hpFill.Size = UDim2.fromScale(1, 1)
    hpFill.Parent = hpBg

    local nameLbl = Instance.new("TextLabel")
    nameLbl.BackgroundTransparency = 1
    nameLbl.AnchorPoint = Vector2.new(0.5, 1)
    nameLbl.Size = UDim2.fromOffset(220, 16)
    nameLbl.Font = Enum.Font.Code
    nameLbl.TextSize = 11
    nameLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
    nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    nameLbl.TextStrokeTransparency = 0.1
    nameLbl.Visible = false
    nameLbl.Parent = holder

    local infoLbl = Instance.new("TextLabel")
    infoLbl.BackgroundTransparency = 1
    infoLbl.AnchorPoint = Vector2.new(0.5, 0)
    infoLbl.Size = UDim2.fromOffset(220, 16)
    infoLbl.Font = Enum.Font.Code
    infoLbl.TextSize = 10
    infoLbl.TextColor3 = Color3.fromRGB(205, 205, 212)
    infoLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
    infoLbl.TextStrokeTransparency = 0.15
    infoLbl.Visible = false
    infoLbl.Parent = holder

    local tracer = makeLineFrame(holder, 1.0)
    tracer.BackgroundTransparency = 0.35

    local entry = {
        Holder = holder,
        FullBox = fullBox,
        Corners = corners,
        Skel = skel,
        JointDots = jointDots,
        HeadDot = headDot,
        HpBg = hpBg,
        HpFill = hpFill,
        NameLbl = nameLbl,
        InfoLbl = infoLbl,
        Tracer = tracer,
    }
    State.PlayerEsp[plr] = entry
    return entry
end

local function hidePlayerEspEntry(entry)
    entry.FullBox.Visible = false
    for i = 1, 8 do entry.Corners[i].Visible = false end
    for i = 1, 14 do entry.Skel[i].Visible = false end
    for i = 1, 4 do entry.JointDots[i].Visible = false end
    entry.HeadDot.Visible = false
    entry.HpBg.Visible = false
    entry.NameLbl.Visible = false
    entry.InfoLbl.Visible = false
    entry.Tracer.Visible = false
end

local function removeChams(plr)
    local h = State.ChamsMap[plr]
    if h then
        pcall(function() h:Destroy() end)
        State.ChamsMap[plr] = nil
    end
end

local function removePlayerEsp(plr)
    local entry = State.PlayerEsp[plr]
    if entry then
        pcall(function() entry.Holder:Destroy() end)
        State.PlayerEsp[plr] = nil
    end
    removeChams(plr)
end

for _, plr in ipairs(Players:GetPlayers()) do
    if plr ~= LocalPlayer then
        createPlayerEspEntry(plr)
    end
end
addConn(Players.PlayerAdded, function(plr)
    if plr ~= LocalPlayer then
        createPlayerEspEntry(plr)
    end
end)
addConn(Players.PlayerRemoving, removePlayerEsp)

-- ============================================================================
-- WORLD TRACKER (COLLECTIONSERVICE + HARVESTABLES + DEPLOYABLES)
-- ============================================================================
local function getWorldPos(inst)
    if inst:IsA("BasePart") then
        return inst.Position
    elseif inst:IsA("Model") then
        local pp = inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart")
        if pp then return pp.Position end
    end
    return nil
end

local function trackWorldItem(inst, category, label)
    if inst and inst.Parent then
        State.WorldTracked[inst] = { Category = category, Label = label }
    end
end

local function untrackWorldItem(inst)
    State.WorldTracked[inst] = nil
end

local function classifyTagged(inst, tag)
    if tag == "MonumentLootBox" then
        return "LootBox", "[CRATE] " .. (inst:GetAttribute("ContainerTitle") or inst:GetAttribute("DisplayName") or inst.Name)
    elseif tag == "InventoryPickup" then
        local itemId = inst:GetAttribute("PickupItemId") or inst:GetAttribute("ItemId") or inst.Name
        return "Dropped", "[DROP] " .. tostring(itemId)
    elseif tag == "InventoryContainer" then
        local title = inst:GetAttribute("ContainerTitle") or inst:GetAttribute("DisplayName") or inst.Name
        return "Container", "[BOX] " .. tostring(title)
    elseif tag == "BriskRuntimeSentinel" then
        return "Sentinel", "[SENTINEL]"
    elseif tag == "BriskHelicopter" then
        return "Heli", "[HELI]"
    elseif tag == "Furnace" then
        return "Furnace", "[FURNACE]"
    elseif tag == "Deployable" then
        local depId = inst:GetAttribute("DeployableItemId") or inst.Name
        return "Deployable", "[DEP] " .. tostring(depId)
    end
    return nil, nil
end

for _, tag in ipairs({ "MonumentLootBox", "InventoryPickup", "InventoryContainer", "BriskRuntimeSentinel", "BriskHelicopter", "Furnace", "Deployable" }) do
    for _, inst in ipairs(CollectionService:GetTagged(tag)) do
        local cat, lbl = classifyTagged(inst, tag)
        if cat then trackWorldItem(inst, cat, lbl) end
    end
    addConn(CollectionService:GetInstanceAddedSignal(tag), function(inst)
        local cat, lbl = classifyTagged(inst, tag)
        if cat then trackWorldItem(inst, cat, lbl) end
    end)
    addConn(CollectionService:GetInstanceRemovedSignal(tag), untrackWorldItem)
end

local function registerHarvestable(inst)
    local n = inst.Name
    if n == "IronOre" then
        trackWorldItem(inst, "Ore", "[IRON]")
    elseif n == "NitrateOre" then
        trackWorldItem(inst, "Ore", "[NITRATE]")
    elseif n == "Stone" then
        trackWorldItem(inst, "Ore", "[STONE]")
    end
end

local harvestFolder = workspace:FindFirstChild("SpawnedHarvestables")
if harvestFolder then
    for _, ch in ipairs(harvestFolder:GetChildren()) do
        registerHarvestable(ch)
    end
    addConn(harvestFolder.ChildAdded, registerHarvestable)
    addConn(harvestFolder.ChildRemoved, untrackWorldItem)
end

-- Track Territory Flags & Turrets in PlacedDeployables / PlacedBuildings
local function checkBuildingOrDeployable(inst)
    if inst:GetAttribute("IsTerritoryFlag") == true then
        trackWorldItem(inst, "Flag", "[FLAG / CORE]")
    elseif string.find(string.lower(inst.Name), "turret", 1, true) then
        trackWorldItem(inst, "Deployable", "[TURRET]")
    end
end
for _, folderName in ipairs({ "PlacedDeployables", "PlacedBuildings" }) do
    local fld = workspace:FindFirstChild(folderName)
    if fld then
        for _, ch in ipairs(fld:GetChildren()) do
            checkBuildingOrDeployable(ch)
        end
        addConn(fld.ChildAdded, checkBuildingOrDeployable)
        addConn(fld.ChildRemoved, untrackWorldItem)
    end
end

-- ============================================================================
-- CAMERA / THIRD PERSON / FREECAM / MOVEMENT / PROMPTS
-- ============================================================================
local function restoreThirdPersonArms()
    for part, origT in pairs(State.OriginalArms) do
        if part and part.Parent then
            part.Transparency = origT
        end
    end
    table.clear(State.OriginalArms)
end

local function applyThirdPersonState(enabled)
    if enabled then
        LocalPlayer.CameraMode = Enum.CameraMode.Classic
        LocalPlayer.CameraMinZoomDistance = Config.ThirdPersonDist
        LocalPlayer.CameraMaxZoomDistance = math.max(Config.ThirdPersonDist, 22)
    else
        LocalPlayer.CameraMode = Enum.CameraMode.LockFirstPerson
        LocalPlayer.CameraMinZoomDistance = 0.5
        LocalPlayer.CameraMaxZoomDistance = 0.5
        restoreThirdPersonArms()
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.CameraOffset = Vector3.zero
        end
    end
end

local function applyFreecamState(enabled)
    Camera = workspace.CurrentCamera
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if enabled then
        if Camera then
            State.PrevCameraType = Camera.CameraType
            State.FreecamCFrame = Camera.CFrame
            Camera.CameraType = Enum.CameraType.Scriptable
        end
        if hrp then
            hrp.Anchored = true
        end
    else
        if hrp then
            hrp.Anchored = false
        end
        if Camera then
            Camera.CameraType = State.PrevCameraType or Enum.CameraType.Custom
        end
        if hum and Camera then
            Camera.CameraSubject = hum
        end
        State.FreecamCFrame = nil
    end
end

local function restoreNoclip()
    for part, origCollide in pairs(State.OriginalCollision) do
        if part and part.Parent then
            part.CanCollide = origCollide
        end
    end
    table.clear(State.OriginalCollision)
end

local FlyBodyVel = nil
local FlyBodyGyro = nil
local function cleanupFly()
    if FlyBodyVel then pcall(function() FlyBodyVel:Destroy() end) FlyBodyVel = nil end
    if FlyBodyGyro then pcall(function() FlyBodyGyro:Destroy() end) FlyBodyGyro = nil end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.PlatformStand = false
    end
end

local OrigGravity = workspace.Gravity
local function applyLowGravity(enabled)
    workspace.Gravity = enabled and 75 or OrigGravity
end

local function applyNoGrass(enabled)
    if hasSetHiddenProp then
        pcall(function()
            sethiddenproperty(workspace.Terrain, "Decoration", not enabled)
        end)
    end
end

local function applyInstantPrompts(enabled)
    if enabled then
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ProximityPrompt") then
                if State.OriginalPrompts[d] == nil then
                    State.OriginalPrompts[d] = d.HoldDuration
                end
                d.HoldDuration = 0
            end
        end
    else
        for pr, origDur in pairs(State.OriginalPrompts) do
            if pr and pr.Parent then
                pr.HoldDuration = origDur
            end
        end
        table.clear(State.OriginalPrompts)
    end
end

addConn(workspace.DescendantAdded, function(d)
    if not State.Unloaded and Config.InstantPrompts and d:IsA("ProximityPrompt") then
        if State.OriginalPrompts[d] == nil then
            State.OriginalPrompts[d] = d.HoldDuration
        end
        d.HoldDuration = 0
    end
end)

addConn(UserInputService.JumpRequest, function()
    if State.Unloaded or not Config.InfJump then
        return
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum and hum.Health > 0 then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end)

addConn(RunService.Stepped, function()
    if State.Unloaded then
        return
    end
    local char = LocalPlayer.Character
    if not char then
        return
    end
    if Config.Noclip then
        for _, d in ipairs(char:GetDescendants()) do
            if d:IsA("BasePart") then
                if State.OriginalCollision[d] == nil then
                    State.OriginalCollision[d] = d.CanCollide
                end
                d.CanCollide = false
            end
        end
    elseif next(State.OriginalCollision) ~= nil then
        restoreNoclip()
    end
end)

-- ============================================================================
-- LIGHTING & ANTI-AFK
-- ============================================================================
local function snapshotLighting()
    if not State.OriginalLighting then
        State.OriginalLighting = {
            Brightness = Lighting.Brightness,
            ClockTime = Lighting.ClockTime,
            FogEnd = Lighting.FogEnd,
            FogStart = Lighting.FogStart,
            GlobalShadows = Lighting.GlobalShadows,
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
        }
    end
end

local function syncEnvironmentLighting()
    if not Config.Fullbright and not Config.CustomTimeEnabled and not Config.NoFog then
        if State.OriginalLighting then
            for k, v in pairs(State.OriginalLighting) do
                Lighting[k] = v
            end
            State.OriginalLighting = nil
        end
        return
    end
    snapshotLighting()
    if Config.Fullbright then
        Lighting.Brightness = 2
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(190, 190, 190)
        Lighting.OutdoorAmbient = Color3.fromRGB(190, 190, 190)
    elseif State.OriginalLighting then
        Lighting.Brightness = State.OriginalLighting.Brightness
        Lighting.GlobalShadows = State.OriginalLighting.GlobalShadows
        Lighting.Ambient = State.OriginalLighting.Ambient
        Lighting.OutdoorAmbient = State.OriginalLighting.OutdoorAmbient
    end
    if Config.CustomTimeEnabled then
        Lighting.ClockTime = Config.TimeOfDay
    elseif State.OriginalLighting then
        Lighting.ClockTime = State.OriginalLighting.ClockTime
    end
    if Config.NoFog then
        Lighting.FogEnd = 100000
        Lighting.FogStart = 100000
    elseif State.OriginalLighting then
        Lighting.FogEnd = State.OriginalLighting.FogEnd
        Lighting.FogStart = State.OriginalLighting.FogStart
    end
end

addConn(LocalPlayer.Idled, function()
    if not State.Unloaded and Config.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
    end
end)

-- ============================================================================
-- RENDER & HEARTBEAT LOOPS
-- ============================================================================
local StatusBadgeLbl = nil
local RENDER_BIND_NAME = "OcelHub_Render_" .. tostring(math.floor(os.clock() * 1000))

RunService:BindToRenderStep(RENDER_BIND_NAME, Enum.RenderPriority.Last.Value + 5, function(dt)
    if State.Unloaded then
        return
    end
    Camera = workspace.CurrentCamera
    if not Camera then
        return
    end

    if StatusBadgeLbl then
        StatusBadgeLbl.Text = string.format("%s | SHOTS:%d", State.HookModeLabel, State.HookedShots)
    end

    -- No Camera Bob / Shield Kick
    if Config.NoCameraBob then
        if LocalPlayer:GetAttribute("CameraBob") ~= false then
            LocalPlayer:SetAttribute("CameraBob", false)
        end
        pcall(function() RunService:UnbindFromRenderStep("BriskShieldKick") end)
    end

    -- Freecam (mobile thumbstick + camera direction)
    if Config.Freecam and State.FreecamCFrame then
        Camera.CameraType = Enum.CameraType.Scriptable
        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.MoveDirection.Magnitude > 0.05 then
            local md = hum.MoveDirection
            local flatLook = Vector3.new(State.FreecamCFrame.LookVector.X, 0, State.FreecamCFrame.LookVector.Z)
            local flatRight = Vector3.new(State.FreecamCFrame.RightVector.X, 0, State.FreecamCFrame.RightVector.Z)
            local fwd = flatLook.Magnitude > 0.01 and md:Dot(flatLook.Unit) or 0
            local right = flatRight.Magnitude > 0.01 and md:Dot(flatRight.Unit) or 0
            local move = (State.FreecamCFrame.LookVector * fwd + State.FreecamCFrame.RightVector * right)
            if move.Magnitude > 0.01 then
                State.FreecamCFrame = State.FreecamCFrame + move.Unit * Config.FreecamSpeed * dt
            end
        end
        Camera.CFrame = State.FreecamCFrame
    elseif Config.ThirdPerson then
        -- Third Person + Fix Invisible Arms (GunArmHider sets Transparency=1 & LocalTransparencyModifier=1)
        if LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
            LocalPlayer.CameraMode = Enum.CameraMode.Classic
        end
        LocalPlayer.CameraMinZoomDistance = Config.ThirdPersonDist
        LocalPlayer.CameraMaxZoomDistance = math.max(Config.ThirdPersonDist, 22)

        local char = LocalPlayer.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then
            hum.CameraOffset = Vector3.new(Config.ThirdPersonOffsetX, Config.ThirdPersonOffsetY, 0)
        end
        if char then
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") then
                    if not d:FindFirstAncestorOfClass("Tool") then
                        d.LocalTransparencyModifier = 0
                    end
                    if d.Name == "Left Arm" or d.Name == "Right Arm" then
                        if d.Transparency > 0.5 then
                            if State.OriginalArms[d] == nil then
                                State.OriginalArms[d] = d.Transparency
                            end
                            d.Transparency = 0
                        end
                    end
                end
            end
        end
    end

    if Config.CustomFOVEnabled then
        Camera.FieldOfView = Config.CustomFOV
    end

    -- FOV Circle
    if Config.ShowFOV and (Config.SilentAim or Config.CameraAimbot or Config.Triggerbot) then
        FovFrame.Size = UDim2.fromOffset(Config.AimFOV * 2, Config.AimFOV * 2)
        FovFrame.Visible = true
    else
        FovFrame.Visible = false
    end

    -- Custom Crosshair + Hit Pulse
    if Config.CustomCrosshair then
        CrosshairHolder.Visible = true
        local hitAge = os.clock() - State.LastCrosshairHit
        local gap = (hitAge < 0.14) and 10 or 7
        chTop.Position = UDim2.new(0.5, 0, 0.5, -gap)
        chBot.Position = UDim2.new(0.5, 0, 0.5, gap)
        chLeft.Position = UDim2.new(0.5, -gap, 0.5, 0)
        chRight.Position = UDim2.new(0.5, gap, 0.5, 0)
    else
        CrosshairHolder.Visible = false
    end

    -- Target Tracking + Snapline + Target HUD
    local activeTarget = nil
    if Config.SilentAim or Config.CameraAimbot or Config.TargetHUD or Config.ShowAimSnapline then
        activeTarget = getBestAimTarget(Config.AimFOV)
        State.CurrentTarget = activeTarget
    else
        State.CurrentTarget = nil
    end

    local vp = Camera.ViewportSize
    local vpCenter = Vector2.new(vp.X * 0.5, vp.Y * 0.5)

    if Config.ShowAimSnapline and Config.SilentAim and activeTarget and activeTarget.ScreenPos then
        setLine2D(AimSnapline, vpCenter, activeTarget.ScreenPos)
    else
        AimSnapline.Visible = false
    end

    if Config.TargetHUD and activeTarget and activeTarget.Model then
        local mdl = activeTarget.Model
        local hum = mdl:FindFirstChildOfClass("Humanoid")
        local nameTxt = activeTarget.Player and activeTarget.Player.Name or mdl.Name
        local held = mdl:FindFirstChildOfClass("Tool")
        thName.Text = "TARGET // " .. nameTxt
        if hum then
            local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
            thBarFill.Size = UDim2.fromScale(pct, 1)
            thMeta.Text = string.format("%d/%d HP | %dm%s",
                math.floor(hum.Health), math.floor(hum.MaxHealth),
                math.floor(activeTarget.WorldDist or 0),
                held and (" | " .. held.Name) or "")
        else
            thBarFill.Size = UDim2.fromScale(1, 1)
            thMeta.Text = string.format("SENTINEL | %dm", math.floor(activeTarget.WorldDist or 0))
        end
        TargetHud.Visible = true
    else
        TargetHud.Visible = false
    end

    -- Camera Aimbot
    if Config.CameraAimbot and activeTarget and activeTarget.Part and not Config.Freecam then
        local aimPoint = computeBallisticAimPoint(Camera.CFrame.Position, activeTarget, getEquippedTool())
        local desiredCF = CFrame.lookAt(Camera.CFrame.Position, aimPoint)
        local alpha = math.clamp(1 / math.max(Config.AimSmooth, 1), 0.05, 1)
        Camera.CFrame = Camera.CFrame:Lerp(desiredCF, alpha)
    end

    -- Triggerbot
    if Config.Triggerbot then
        local tool = getEquippedTool()
        if tool and tool:FindFirstChild("ClientGun") then
            local trigTarget = getBestAimTarget(28)
            if trigTarget and (os.clock() - State.LastTriggerShot) > 0.08 then
                State.LastTriggerShot = os.clock()
                pcall(function() tool:Activate() end)
            end
        end
    end

    -- Auto-Swing Melee / Farm
    if Config.AutoSwingMelee or Config.AutoSwingFarm then
        local tool = getEquippedTool()
        if tool and tool:FindFirstChild("HammerClient") then
            local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp and (os.clock() - State.LastMeleeSwing) > 0.25 then
                local hit = (Config.AutoSwingMelee and getBestMeleeTarget(hrp.Position))
                    or (Config.AutoSwingFarm and getBestHarvestablePos(hrp.Position, 11))
                if hit then
                    State.LastMeleeSwing = os.clock()
                    pcall(function() tool:Activate() end)
                end
            end
        end
    end

    -- Admin Detector + Player ESP + Anatomical Skeletons + Radar
    local camPos = Camera.CFrame.Position
    local camYaw = math.atan2(-Camera.CFrame.LookVector.X, -Camera.CFrame.LookVector.Z)
    local cosY, sinY = math.cos(camYaw), math.sin(camYaw)
    local arrowIdx = 0
    local radarIdx = 0
    local adminsFound = {}

    RadarFrame.Visible = Config.RadarEnabled

    for plr, entry in pairs(State.PlayerEsp) do
        if Config.AdminAlert and isPlayerAdmin(plr) then
            table.insert(adminsFound, isAdminInvisible(plr) and (plr.Name .. "[INVIS]") or plr.Name)
        end

        local char = plr.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        local friendly = Config.EspTeamCheck and isFriendlyPlayer(plr)
        local alive = char and hum and hrp and hum.Health > 0

        -- Radar dot
        if Config.RadarEnabled and alive and not friendly and radarIdx < #State.RadarDots then
            local rel = hrp.Position - camPos
            local distXZ = math.sqrt(rel.X * rel.X + rel.Z * rel.Z)
            if distXZ <= Config.RadarRange then
                local rx = (rel.X * cosY - rel.Z * sinY) / Config.RadarRange
                local rz = (rel.X * sinY + rel.Z * cosY) / Config.RadarRange
                local clamped = Vector2.new(rx, rz)
                if clamped.Magnitude > 0.94 then
                    clamped = clamped.Unit * 0.94
                end
                radarIdx = radarIdx + 1
                local dot = State.RadarDots[radarIdx]
                dot.Position = UDim2.fromScale(0.5 + clamped.X * 0.48, 0.5 + clamped.Y * 0.48)
                dot.BackgroundColor3 = isAdminInvisible(plr) and Color3.fromRGB(160, 160, 175) or Color3.fromRGB(255, 255, 255)
                dot.Visible = true
            end
        end

        local shouldShow = Config.EspEnabled and alive and not friendly
        if shouldShow then
            local dist = (hrp.Position - camPos).Magnitude
            if dist <= Config.EspMaxDist then
                -- Chams
                if Config.EspChams then
                    local hl = State.ChamsMap[plr]
                    if not hl or hl.Parent ~= char then
                        removeChams(plr)
                        hl = Instance.new("Highlight")
                        hl.Name = "OcelChams"
                        hl.FillColor = Color3.fromRGB(255, 255, 255)
                        hl.OutlineColor = Color3.fromRGB(255, 255, 255)
                        hl.FillTransparency = 0.72
                        hl.OutlineTransparency = 0
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.Adornee = char
                        hl.Parent = char
                        State.ChamsMap[plr] = hl
                    end
                else
                    removeChams(plr)
                end

                local topWorld = (head and head.Position or hrp.Position) + Vector3.new(0, 1.1, 0)
                local botWorld = hrp.Position - Vector3.new(0, 3.0, 0)
                local topSP, topVis = Camera:WorldToViewportPoint(topWorld)
                local botSP, botVis = Camera:WorldToViewportPoint(botWorld)

                if (topVis or botVis) and topSP.Z > 0 and botSP.Z > 0 then
                    local boxH = math.max(12, math.abs(botSP.Y - topSP.Y))
                    local boxW = math.max(8, boxH * 0.56)
                    local cx = topSP.X
                    local topY = math.min(topSP.Y, botSP.Y)
                    local leftX = cx - boxW * 0.5
                    local rightX = cx + boxW * 0.5
                    local botY = topY + boxH

                    if Config.EspBoxes then
                        if Config.EspBoxStyle == "Full" then
                            entry.FullBox.Position = UDim2.fromOffset(leftX, topY)
                            entry.FullBox.Size = UDim2.fromOffset(boxW, boxH)
                            entry.FullBox.Visible = true
                            for i = 1, 8 do entry.Corners[i].Visible = false end
                        else
                            entry.FullBox.Visible = false
                            local cl = math.max(4, math.min(boxW * 0.28, boxH * 0.22))
                            local t = 1.4
                            local c = entry.Corners
                            c[1].Position = UDim2.fromOffset(leftX, topY);           c[1].Size = UDim2.fromOffset(cl, t); c[1].Visible = true
                            c[2].Position = UDim2.fromOffset(leftX, topY);           c[2].Size = UDim2.fromOffset(t, cl); c[2].Visible = true
                            c[3].Position = UDim2.fromOffset(rightX - cl, topY);     c[3].Size = UDim2.fromOffset(cl, t); c[3].Visible = true
                            c[4].Position = UDim2.fromOffset(rightX - t, topY);      c[4].Size = UDim2.fromOffset(t, cl); c[4].Visible = true
                            c[5].Position = UDim2.fromOffset(leftX, botY - t);       c[5].Size = UDim2.fromOffset(cl, t); c[5].Visible = true
                            c[6].Position = UDim2.fromOffset(leftX, botY - cl);      c[6].Size = UDim2.fromOffset(t, cl); c[6].Visible = true
                            c[7].Position = UDim2.fromOffset(rightX - cl, botY - t); c[7].Size = UDim2.fromOffset(cl, t); c[7].Visible = true
                            c[8].Position = UDim2.fromOffset(rightX - t, botY - cl); c[8].Size = UDim2.fromOffset(t, cl); c[8].Visible = true
                        end
                    else
                        entry.FullBox.Visible = false
                        for i = 1, 8 do entry.Corners[i].Visible = false end
                    end

                    -- Anatomical Skeleton ESP (R6 joints + R15 elbows/knees)
                    if Config.EspSkeleton then
                        if hum.RigType == Enum.HumanoidRigType.R6 then
                            local segs, joints = getR6SkeletonSegments(char)
                            if segs then
                                for i = 1, 14 do
                                    local seg = segs[i]
                                    if seg then
                                        local sA, visA = Camera:WorldToViewportPoint(seg[1])
                                        local sB, visB = Camera:WorldToViewportPoint(seg[2])
                                        if (visA or visB) and sA.Z > 0 and sB.Z > 0 then
                                            setLine2D(entry.Skel[i], Vector2.new(sA.X, sA.Y), Vector2.new(sB.X, sB.Y))
                                        else
                                            entry.Skel[i].Visible = false
                                        end
                                    else
                                        entry.Skel[i].Visible = false
                                    end
                                end
                                for i = 1, 4 do
                                    local jp = Config.EspJointDots and joints and joints[i] or nil
                                    if jp then
                                        local jsp, jvis = Camera:WorldToViewportPoint(jp)
                                        if jvis and jsp.Z > 0 then
                                            entry.JointDots[i].Position = UDim2.fromOffset(jsp.X, jsp.Y)
                                            entry.JointDots[i].Visible = true
                                        else
                                            entry.JointDots[i].Visible = false
                                        end
                                    else
                                        entry.JointDots[i].Visible = false
                                    end
                                end
                            else
                                for i = 1, 14 do entry.Skel[i].Visible = false end
                                for i = 1, 4 do entry.JointDots[i].Visible = false end
                            end
                        else
                            for i = 1, 14 do
                                local pair = R15_BONES[i]
                                if pair then
                                    local pA = char:FindFirstChild(pair[1])
                                    local pB = char:FindFirstChild(pair[2])
                                    if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
                                        local sA, visA = Camera:WorldToViewportPoint(pA.Position)
                                        local sB, visB = Camera:WorldToViewportPoint(pB.Position)
                                        if (visA or visB) and sA.Z > 0 and sB.Z > 0 then
                                            setLine2D(entry.Skel[i], Vector2.new(sA.X, sA.Y), Vector2.new(sB.X, sB.Y))
                                        else
                                            entry.Skel[i].Visible = false
                                        end
                                    else
                                        entry.Skel[i].Visible = false
                                    end
                                else
                                    entry.Skel[i].Visible = false
                                end
                            end
                            local r15Joints = { "LeftLowerArm", "RightLowerArm", "LeftLowerLeg", "RightLowerLeg" }
                            for i = 1, 4 do
                                local jp = Config.EspJointDots and char:FindFirstChild(r15Joints[i]) or nil
                                if jp and jp:IsA("BasePart") then
                                    local jsp, jvis = Camera:WorldToViewportPoint(jp.Position)
                                    if jvis and jsp.Z > 0 then
                                        entry.JointDots[i].Position = UDim2.fromOffset(jsp.X, jsp.Y)
                                        entry.JointDots[i].Visible = true
                                    else
                                        entry.JointDots[i].Visible = false
                                    end
                                else
                                    entry.JointDots[i].Visible = false
                                end
                            end
                        end
                    else
                        for i = 1, 14 do entry.Skel[i].Visible = false end
                        for i = 1, 4 do entry.JointDots[i].Visible = false end
                    end

                    -- Head Dot
                    if Config.EspHeadDot and head then
                        local hsp, hvis = Camera:WorldToViewportPoint(head.Position)
                        if hvis and hsp.Z > 0 then
                            entry.HeadDot.Position = UDim2.fromOffset(hsp.X, hsp.Y)
                            entry.HeadDot.Visible = true
                        else
                            entry.HeadDot.Visible = false
                        end
                    else
                        entry.HeadDot.Visible = false
                    end

                    -- Health Bar
                    if Config.EspHealth then
                        local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        entry.HpBg.Position = UDim2.fromOffset(leftX - 5, topY)
                        entry.HpBg.Size = UDim2.fromOffset(3, boxH)
                        entry.HpFill.Size = UDim2.fromScale(1, pct)
                        entry.HpBg.Visible = true
                    else
                        entry.HpBg.Visible = false
                    end

                    if Config.EspNames or Config.EspWeapon or Config.EspShowGear then
                        local parts = {}
                        if Config.EspNames then
                            local tag = isAdminInvisible(plr) and "[INVIS] " or ""
                            table.insert(parts, tag .. plr.Name)
                        end
                        local held = char:FindFirstChildOfClass("Tool")
                        if Config.EspWeapon and held then
                            table.insert(parts, "[" .. held.Name .. "]")
                        end
                        if Config.EspShowGear then
                            local bp = plr:FindFirstChildOfClass("Backpack")
                            if bp then
                                local threats = {}
                                for _, t in ipairs(bp:GetChildren()) do
                                    if t:IsA("Tool") and (t.Name == "SR-96" or t.Name == "RocketLauncher" or t.Name == "c4" or t.Name == "Viper" or t.Name == "R80" or t.Name == "Mtac" or t.Name == "MtacS" or t.Name == "K12") then
                                        table.insert(threats, t.Name)
                                    end
                                end
                                if #threats > 0 then
                                    table.insert(parts, "{" .. table.concat(threats, ",") .. "}")
                                end
                            end
                        end
                        entry.NameLbl.Text = table.concat(parts, " ")
                        entry.NameLbl.Position = UDim2.fromOffset(cx, topY - 2)
                        entry.NameLbl.Visible = true
                    else
                        entry.NameLbl.Visible = false
                    end

                    if Config.EspDistance then
                        entry.InfoLbl.Text = string.format("%dm | %d HP", math.floor(dist), math.floor(hum.Health))
                        entry.InfoLbl.Position = UDim2.fromOffset(cx, botY + 2)
                        entry.InfoLbl.Visible = true
                    else
                        entry.InfoLbl.Visible = false
                    end

                    if Config.EspTracers then
                        setLine2D(entry.Tracer, Vector2.new(vp.X * 0.5, vp.Y), Vector2.new(cx, botY))
                    else
                        entry.Tracer.Visible = false
                    end
                else
                    hidePlayerEspEntry(entry)
                    if Config.OffscreenArrows and arrowIdx < #State.ArrowPool then
                        local objSpace = Camera.CFrame:PointToObjectSpace(hrp.Position)
                        local ang = math.atan2(objSpace.X, -objSpace.Z)
                        local radius = math.min(Config.AimFOV + 18, math.min(vp.X, vp.Y) * 0.42)
                        arrowIdx = arrowIdx + 1
                        local arr = State.ArrowPool[arrowIdx]
                        arr.Position = UDim2.fromOffset(vpCenter.X + math.sin(ang) * radius, vpCenter.Y - math.cos(ang) * radius)
                        arr.Rotation = math.deg(ang)
                        arr.Visible = true
                    end
                end
            else
                hidePlayerEspEntry(entry)
                removeChams(plr)
            end
        else
            hidePlayerEspEntry(entry)
            removeChams(plr)
        end
    end

    for i = arrowIdx + 1, #State.ArrowPool do
        State.ArrowPool[i].Visible = false
    end
    for i = radarIdx + 1, #State.RadarDots do
        State.RadarDots[i].Visible = false
    end

    local alerts = {}
    if Config.AdminAlert and #adminsFound > 0 then
        table.insert(alerts, "ADMIN: " .. table.concat(adminsFound, ", "))
    end
    if Config.TurretAlert then
        local myPos = (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character.HumanoidRootPart.Position) or camPos
        local nearTurret = false
        for inst, meta in pairs(State.WorldTracked) do
            if inst.Parent and meta.Label == "[TURRET]" then
                local p = getWorldPos(inst)
                if p and (p - myPos).Magnitude <= 125 then
                    nearTurret = true
                    break
                end
            end
        end
        if nearTurret then
            table.insert(alerts, "TURRET RANGE (<125m)")
        end
    end
    if #alerts > 0 then
        AdminBanner.Text = "[!] " .. table.concat(alerts, "  |  ")
        AdminBanner.Visible = true
    else
        AdminBanner.Visible = false
    end

    -- World ESP
    local anyWorld = Config.WorldLootBoxes or Config.WorldDroppedItems or Config.WorldContainers
        or Config.WorldOres or Config.WorldSentinels or Config.WorldHelicopters
        or Config.WorldFurnaces or Config.WorldDeployables or Config.WorldFlags
    local poolIdx = 0
    if anyWorld then
        for inst, meta in pairs(State.WorldTracked) do
            if not inst.Parent then
                State.WorldTracked[inst] = nil
                continue
            end
            local cat = meta.Category
            local allowed = (cat == "LootBox" and Config.WorldLootBoxes)
                or (cat == "Dropped" and Config.WorldDroppedItems)
                or (cat == "Container" and Config.WorldContainers)
                or (cat == "Ore" and Config.WorldOres)
                or (cat == "Sentinel" and Config.WorldSentinels and inst:GetAttribute("SentinelDead") ~= true)
                or (cat == "Heli" and Config.WorldHelicopters)
                or (cat == "Furnace" and Config.WorldFurnaces)
                or (cat == "Deployable" and Config.WorldDeployables)
                or (cat == "Flag" and Config.WorldFlags)
            if allowed then
                local pos = getWorldPos(inst)
                if pos then
                    local dist = (pos - camPos).Magnitude
                    if dist <= Config.WorldMaxDist then
                        local sp, onScreen = Camera:WorldToViewportPoint(pos)
                        if onScreen and sp.Z > 0 then
                            poolIdx = poolIdx + 1
                            if poolIdx > #State.WorldPool then
                                break
                            end
                            local lbl = State.WorldPool[poolIdx]
                            lbl.Text = string.format("%s [%dm]", meta.Label, math.floor(dist))
                            lbl.Position = UDim2.fromOffset(sp.X, sp.Y)
                            lbl.Visible = true
                        end
                    end
                end
            end
        end
    end
    for i = poolIdx + 1, #State.WorldPool do
        State.WorldPool[i].Visible = false
    end
end)

addConn(RunService.Heartbeat, function(dt)
    if State.Unloaded then
        return
    end
    local tool = getEquippedTool()
    if tool then
        applyWeaponModsToTool(tool)
    end
    updateHitboxes()

    -- No Sentinel Daze Slow
    if Config.NoDaze then
        if LocalPlayer:GetAttribute("SentinelDazeUntil") ~= nil then
            LocalPlayer:SetAttribute("SentinelDazeUntil", nil)
        end
    end

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local hrp = char and char:FindFirstChild("HumanoidRootPart")

    -- Auto-Respawn on death
    if Config.AutoRespawn and (not char or not hum or hum.Health <= 0) then
        if (os.clock() - State.LastRespawnTry) > 2.5 then
            local rpRemote = ReplicatedStorage:FindFirstChild("RespawnPadRemote")
            if rpRemote and rpRemote:IsA("RemoteEvent") then
                State.LastRespawnTry = os.clock()
                pcall(function() rpRemote:FireServer("RespawnRandom") end)
            end
        end
    end

    if not (char and hum and hrp and hum.Health > 0) then
        cleanupFly()
        return
    end

    -- Auto-Pickup Nearby Dropped Items (via fireproximityprompt if available)
    if Config.AutoPickup and hasFirePrompt and (os.clock() - State.LastPickupTry) > 0.25 then
        for inst, meta in pairs(State.WorldTracked) do
            if inst.Parent and meta.Category == "Dropped" then
                local pos = getWorldPos(inst)
                if pos and (pos - hrp.Position).Magnitude <= 12 then
                    local prompt = inst:FindFirstChildWhichIsA("ProximityPrompt", true)
                    if prompt and prompt.Enabled then
                        State.LastPickupTry = os.clock()
                        pcall(fireproximityprompt, prompt)
                        break
                    end
                end
            end
        end
    end

    -- Auto-Bandage
    if Config.AutoBandage and hum.Health <= Config.AutoBandageHP and (os.clock() - State.LastBandageTry) > 3.25 then
        local bandageRemote = ReplicatedStorage:FindFirstChild("BandageUseRemote")
        if bandageRemote and bandageRemote:IsA("RemoteEvent") then
            State.LastBandageTry = os.clock()
            pcall(function() bandageRemote:FireServer() end)
        end
    end

    -- Speed Hack (Anti-rubberband tuned)
    if Config.SpeedEnabled and not Config.Freecam then
        if Config.SpeedMode == "WalkSpeed" then
            hum.WalkSpeed = Config.SpeedValue
        elseif Config.SpeedMode == "Velocity" then
            if hum.MoveDirection.Magnitude > 0.05 then
                local curV = hrp.AssemblyLinearVelocity
                local dir = hum.MoveDirection.Unit
                hrp.AssemblyLinearVelocity = Vector3.new(dir.X * Config.SpeedValue, curV.Y, dir.Z * Config.SpeedValue)
            end
        elseif Config.SpeedMode == "Pulse" then
            State.PulseTick = State.PulseTick + 1
            if hum.MoveDirection.Magnitude > 0.05 and (State.PulseTick % 2 == 0) then
                local curV = hrp.AssemblyLinearVelocity
                local dir = hum.MoveDirection.Unit
                hrp.AssemblyLinearVelocity = Vector3.new(dir.X * Config.SpeedValue, curV.Y, dir.Z * Config.SpeedValue)
            end
        elseif Config.SpeedMode == "CFrame" and hum.MoveDirection.Magnitude > 0.05 then
            local extra = math.max(0, Config.SpeedValue - hum.WalkSpeed)
            hrp.CFrame = hrp.CFrame + (hum.MoveDirection.Unit * extra * dt)
        end
    end

    -- Slide Boost (multiplies SlideVelocity when sliding via MovementClient)
    if Config.SlideBoost then
        local sv = hrp:FindFirstChild("SlideVelocity")
        if sv and sv:IsA("BodyVelocity") and sv.Velocity.Magnitude > 5 then
            local maxSlide = 38 * Config.SlideBoostMult
            if sv.Velocity.Magnitude < maxSlide then
                sv.Velocity = sv.Velocity.Unit * math.min(sv.Velocity.Magnitude * 1.06, maxSlide)
            end
        end
    end

    -- Auto Bhop
    if Config.Bhop and hum.MoveDirection.Magnitude > 0.1 and hum.FloorMaterial ~= Enum.Material.Air and not Config.Freecam then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end

    -- Mobile Fly
    if Config.FlyEnabled and not Config.Freecam then
        if not FlyBodyVel or FlyBodyVel.Parent ~= hrp then
            cleanupFly()
            FlyBodyVel = Instance.new("BodyVelocity")
            FlyBodyVel.MaxForce = Vector3.new(9e4, 9e4, 9e4)
            FlyBodyVel.Velocity = Vector3.zero
            FlyBodyVel.Parent = hrp

            FlyBodyGyro = Instance.new("BodyGyro")
            FlyBodyGyro.MaxTorque = Vector3.new(9e4, 9e4, 9e4)
            FlyBodyGyro.P = 9e4
            FlyBodyGyro.CFrame = hrp.CFrame
            FlyBodyGyro.Parent = hrp
        end
        hum.PlatformStand = true
        Camera = workspace.CurrentCamera
        if Camera then
            FlyBodyGyro.CFrame = Camera.CFrame
            local moveDir = hum.MoveDirection
            if moveDir.Magnitude > 0.05 then
                local flatLook = Vector3.new(Camera.CFrame.LookVector.X, 0, Camera.CFrame.LookVector.Z)
                local flatRight = Vector3.new(Camera.CFrame.RightVector.X, 0, Camera.CFrame.RightVector.Z)
                local fwdDot = flatLook.Magnitude > 0.01 and moveDir:Dot(flatLook.Unit) or 0
                local rightDot = flatRight.Magnitude > 0.01 and moveDir:Dot(flatRight.Unit) or 0
                local flyVec = (Camera.CFrame.LookVector * fwdDot) + (Camera.CFrame.RightVector * rightDot)
                FlyBodyVel.Velocity = (flyVec.Magnitude > 0.01) and (flyVec.Unit * Config.FlySpeed) or Vector3.zero
            else
                FlyBodyVel.Velocity = Vector3.zero
            end
        end
    elseif FlyBodyVel then
        cleanupFly()
    end

    -- Anti-Aim (Spin / Jitter / Random)
    if Config.AntiAimMode ~= "Off" and not Config.FlyEnabled and not Config.Freecam then
        hum.AutoRotate = false
        if Config.AntiAimMode == "Spin" then
            State.SpinAngle = (State.SpinAngle + Config.AntiAimSpeed * dt * 10) % 360
        elseif Config.AntiAimMode == "Jitter" then
            State.SpinAngle = (State.SpinAngle == 90) and -90 or 90
        elseif Config.AntiAimMode == "Random" then
            State.SpinAngle = math.random(-180, 180)
        end
        hrp.CFrame = CFrame.new(hrp.Position) * CFrame.Angles(0, math.rad(State.SpinAngle), 0)
    elseif not hum.AutoRotate then
        hum.AutoRotate = true
    end

    if Config.FallClamp then
        local v = hrp.AssemblyLinearVelocity
        if v.Y < -55 then
            hrp.AssemblyLinearVelocity = Vector3.new(v.X, -55, v.Z)
        end
    end
end)

-- ============================================================================
-- MONOCHROME NOIR MOBILE UI (OCEL-HUB v3.0)
-- ============================================================================
local MONO = {
    Bg = Color3.fromRGB(9, 9, 11),
    Panel = Color3.fromRGB(15, 15, 19),
    Card = Color3.fromRGB(22, 22, 27),
    CardHover = Color3.fromRGB(32, 32, 39),
    Border = Color3.fromRGB(48, 48, 56),
    White = Color3.fromRGB(255, 255, 255),
    Text = Color3.fromRGB(242, 242, 246),
    Muted = Color3.fromRGB(138, 138, 148),
    DarkText = Color3.fromRGB(9, 9, 11),
}

local MenuGui = Instance.new("ScreenGui")
MenuGui.Name = "OcelHub_Menu"
MenuGui.IgnoreGuiInset = true
MenuGui.ResetOnSpawn = false
MenuGui.DisplayOrder = 999999
MenuGui.Parent = GuiParent

local UiScale = Instance.new("UIScale")
UiScale.Parent = MenuGui

local function updateUiScale()
    Camera = workspace.CurrentCamera
    if not Camera then return end
    local vp = Camera.ViewportSize
    local s = math.min(vp.X / 520, vp.Y / 360)
    UiScale.Scale = math.clamp(s, 0.72, 1.15)
end
updateUiScale()
if Camera then
    addConn(Camera:GetPropertyChangedSignal("ViewportSize"), updateUiScale)
end

local function makeCorner(parent, r)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, r or 6)
    c.Parent = parent
    return c
end

local function makeStroke(parent, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or MONO.Border
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = parent
    return s
end

local function makeDraggable(dragHandle, targetFrame, onTapOnly)
    local activeInput = nil
    local dragStart = nil
    local startPos = nil
    local moved = false

    addConn(dragHandle.InputBegan, function(input)
        if not activeInput and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            activeInput = input
            moved = false
            dragStart = input.Position
            startPos = targetFrame.Position
        end
    end)

    addConn(UserInputService.InputChanged, function(input)
        if not activeInput then return end
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement and activeInput.UserInputType == Enum.UserInputType.MouseButton1
        if (isTouch and input == activeInput) or isMouse then
            local delta = input.Position - dragStart
            if delta.Magnitude > 8 then
                moved = true
            end
            local sc = UiScale.Scale
            targetFrame.Position = UDim2.new(
                startPos.X.Scale,
                startPos.X.Offset + delta.X / sc,
                startPos.Y.Scale,
                startPos.Y.Offset + delta.Y / sc
            )
        end
    end)

    addConn(UserInputService.InputEnded, function(input)
        if activeInput and (input == activeInput or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
            activeInput = nil
            if not moved and onTapOnly then
                onTapOnly()
            end
        end
    end)
end

-- Main Window
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainWindow"
MainFrame.Size = UDim2.fromOffset(485, 325)
MainFrame.Position = UDim2.new(0.5, -242, 0.5, -162)
MainFrame.BackgroundColor3 = MONO.Bg
MainFrame.BorderSizePixel = 0
MainFrame.Parent = MenuGui
makeCorner(MainFrame, 8)
makeStroke(MainFrame, MONO.Border, 1.3)

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 36)
Header.BackgroundColor3 = MONO.Panel
Header.BorderSizePixel = 0
Header.Parent = MainFrame
makeCorner(Header, 8)

local HeaderFix = Instance.new("Frame")
HeaderFix.Size = UDim2.new(1, 0, 0, 8)
HeaderFix.Position = UDim2.new(0, 0, 1, -8)
HeaderFix.BackgroundColor3 = MONO.Panel
HeaderFix.BorderSizePixel = 0
HeaderFix.Parent = Header

local HeaderLine = Instance.new("Frame")
HeaderLine.Size = UDim2.new(1, 0, 0, 1)
HeaderLine.Position = UDim2.new(0, 0, 1, 0)
HeaderLine.BackgroundColor3 = MONO.Border
HeaderLine.BorderSizePixel = 0
HeaderLine.Parent = Header

local TitleLbl = Instance.new("TextLabel")
TitleLbl.BackgroundTransparency = 1
TitleLbl.Position = UDim2.fromOffset(12, 0)
TitleLbl.Size = UDim2.new(0.5, 0, 1, 0)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 14
TitleLbl.TextColor3 = MONO.White
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Text = "OCEL-HUB  v3.0"
TitleLbl.Parent = Header

StatusBadgeLbl = Instance.new("TextLabel")
StatusBadgeLbl.BackgroundTransparency = 1
StatusBadgeLbl.Position = UDim2.new(0.45, 0, 0, 0)
StatusBadgeLbl.Size = UDim2.new(0.45, 0, 1, 0)
StatusBadgeLbl.Font = Enum.Font.Code
StatusBadgeLbl.TextSize = 11
StatusBadgeLbl.TextColor3 = MONO.Muted
StatusBadgeLbl.TextXAlignment = Enum.TextXAlignment.Right
StatusBadgeLbl.Text = State.HookModeLabel .. " | SHOTS:0"
StatusBadgeLbl.Parent = Header

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.fromOffset(26, 24)
HideBtn.Position = UDim2.new(1, -32, 0.5, -12)
HideBtn.BackgroundColor3 = MONO.Card
HideBtn.Font = Enum.Font.GothamBold
HideBtn.TextSize = 12
HideBtn.TextColor3 = MONO.White
HideBtn.Text = "—"
HideBtn.Parent = Header
makeCorner(HideBtn, 5)
makeStroke(HideBtn, MONO.Border, 1)

makeDraggable(Header, MainFrame, nil)

-- Floating OCEL Pill
local TogglePill = Instance.new("TextButton")
TogglePill.Name = "OcelTogglePill"
TogglePill.Size = UDim2.fromOffset(68, 30)
TogglePill.Position = UDim2.fromOffset(14, 54)
TogglePill.BackgroundColor3 = MONO.Bg
TogglePill.Font = Enum.Font.GothamBold
TogglePill.TextSize = 12
TogglePill.TextColor3 = MONO.White
TogglePill.Text = "OCEL"
TogglePill.AutoButtonColor = false
TogglePill.Parent = MenuGui
makeCorner(TogglePill, 15)
makeStroke(TogglePill, MONO.White, 1.3)

local function setMenuOpen(open)
    State.MenuOpen = open
    MainFrame.Visible = open
end

makeDraggable(TogglePill, TogglePill, function()
    setMenuOpen(not State.MenuOpen)
end)
addConn(HideBtn.MouseButton1Click, function()
    setMenuOpen(false)
end)

-- Draggable Mobile Quick-Bar
local QuickBar = Instance.new("Frame")
QuickBar.Name = "QuickBar"
QuickBar.Size = UDim2.fromOffset(358, 28)
QuickBar.Position = UDim2.new(0.5, -179, 0, 10)
QuickBar.BackgroundColor3 = MONO.Bg
QuickBar.BackgroundTransparency = 0.14
QuickBar.Parent = MenuGui
makeCorner(QuickBar, 14)
makeStroke(QuickBar, MONO.Border, 1)

local qbLayout = Instance.new("UIListLayout")
qbLayout.FillDirection = Enum.FillDirection.Horizontal
qbLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
qbLayout.VerticalAlignment = Enum.VerticalAlignment.Center
qbLayout.Padding = UDim.new(0, 4)
qbLayout.Parent = QuickBar

local QuickDrag = Instance.new("TextLabel")
QuickDrag.Size = UDim2.fromOffset(18, 22)
QuickDrag.BackgroundTransparency = 1
QuickDrag.Font = Enum.Font.Code
QuickDrag.TextSize = 11
QuickDrag.TextColor3 = MONO.Muted
QuickDrag.Text = "::"
QuickDrag.Active = true
QuickDrag.Parent = QuickBar
makeDraggable(QuickDrag, QuickBar, nil)

local UiSyncCallbacks = {}
local function syncAllUiControls()
    for _, fn in ipairs(UiSyncCallbacks) do
        fn()
    end
end

local function makeQuickBtn(label, configKey, onChanged)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.fromOffset(50, 22)
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 10
    btn.Text = label
    btn.AutoButtonColor = false
    btn.Parent = QuickBar
    makeCorner(btn, 10)
    local st = makeStroke(btn, MONO.Border, 1)

    local function sync()
        local on = Config[configKey] == true
        btn.BackgroundColor3 = on and MONO.White or MONO.Card
        btn.TextColor3 = on and MONO.DarkText or MONO.Muted
        st.Color = on and MONO.White or MONO.Border
    end
    sync()
    table.insert(UiSyncCallbacks, sync)

    addConn(btn.MouseButton1Click, function()
        Config[configKey] = not Config[configKey]
        syncAllUiControls()
        if onChanged then onChanged(Config[configKey]) end
    end)
end
makeQuickBtn("SILENT", "SilentAim")
makeQuickBtn("AIM", "CameraAimbot")
makeQuickBtn("3RD", "ThirdPerson", applyThirdPersonState)
makeQuickBtn("FARM", "FarmAura")
makeQuickBtn("SPEED", "SpeedEnabled")
makeQuickBtn("FLY", "FlyEnabled", function(on) if not on then cleanupFly() end end)

-- Left Sidebar
local Sidebar = Instance.new("Frame")
Sidebar.Position = UDim2.fromOffset(8, 45)
Sidebar.Size = UDim2.new(0, 104, 1, -53)
Sidebar.BackgroundColor3 = MONO.Panel
Sidebar.BorderSizePixel = 0
Sidebar.Parent = MainFrame
makeCorner(Sidebar, 6)
makeStroke(Sidebar, MONO.Border, 1)

local SideLayout = Instance.new("UIListLayout")
SideLayout.Padding = UDim.new(0, 5)
SideLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
SideLayout.Parent = Sidebar

local SidePad = Instance.new("UIPadding")
SidePad.PaddingTop = UDim.new(0, 8)
SidePad.PaddingLeft = UDim.new(0, 6)
SidePad.PaddingRight = UDim.new(0, 6)
SidePad.Parent = Sidebar

local ContentHost = Instance.new("Frame")
ContentHost.Position = UDim2.fromOffset(120, 45)
ContentHost.Size = UDim2.new(1, -128, 1, -53)
ContentHost.BackgroundColor3 = MONO.Panel
ContentHost.BorderSizePixel = 0
ContentHost.Parent = MainFrame
makeCorner(ContentHost, 6)
makeStroke(ContentHost, MONO.Border, 1)

local TabPages = {}
local TabButtons = {}

local function selectTab(name)
    State.ActiveTab = name
    for tName, page in pairs(TabPages) do
        page.Visible = (tName == name)
    end
    for tName, info in pairs(TabButtons) do
        local active = (tName == name)
        info.Btn.BackgroundColor3 = active and MONO.White or MONO.Card
        info.Btn.TextColor3 = active and MONO.DarkText or MONO.Muted
        info.Stroke.Color = active and MONO.White or MONO.Border
    end
end

local function createTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 32)
    btn.BackgroundColor3 = MONO.Card
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.Text = name
    btn.AutoButtonColor = false
    btn.Parent = Sidebar
    makeCorner(btn, 5)
    local st = makeStroke(btn, MONO.Border, 1)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.fromScale(1, 1)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = MONO.White
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.CanvasSize = UDim2.fromOffset(0, 0)
    page.Visible = false
    page.Parent = ContentHost

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = page

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 8)
    pad.PaddingBottom = UDim.new(0, 10)
    pad.PaddingLeft = UDim.new(0, 8)
    pad.PaddingRight = UDim.new(0, 10)
    pad.Parent = page

    TabPages[name] = page
    TabButtons[name] = { Btn = btn, Stroke = st }

    addConn(btn.MouseButton1Click, function()
        selectTab(name)
    end)
    return page
end

-- ============================================================================
-- WIDGET BUILDERS
-- ============================================================================
local function addSection(page, title)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Font = Enum.Font.Code
    lbl.TextSize = 11
    lbl.TextColor3 = MONO.Muted
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = "// " .. string.upper(title)
    lbl.Parent = page
end

local function addToggle(page, label, configKey, onChanged)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = MONO.Card
    row.AutoButtonColor = false
    row.Text = ""
    row.Parent = page
    makeCorner(row, 5)
    local rowStroke = makeStroke(row, MONO.Border, 1)

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(1, -64, 1, 0)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = MONO.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = label
    lbl.Parent = row

    local pill = Instance.new("Frame")
    pill.Size = UDim2.fromOffset(38, 18)
    pill.Position = UDim2.new(1, -48, 0.5, -9)
    pill.BorderSizePixel = 0
    pill.Parent = row
    makeCorner(pill, 9)
    local pillStroke = makeStroke(pill, MONO.Border, 1)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.fromOffset(14, 14)
    knob.BorderSizePixel = 0
    knob.Parent = pill
    makeCorner(knob, 7)

    local function sync()
        local on = Config[configKey] == true
        pill.BackgroundColor3 = on and MONO.White or MONO.Bg
        pillStroke.Color = on and MONO.White or MONO.Border
        knob.BackgroundColor3 = on and MONO.DarkText or MONO.Muted
        knob.Position = on and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2)
        rowStroke.Color = on and MONO.White or MONO.Border
    end
    sync()
    table.insert(UiSyncCallbacks, sync)

    addConn(row.MouseButton1Click, function()
        Config[configKey] = not Config[configKey]
        syncAllUiControls()
        if onChanged then
            onChanged(Config[configKey])
        end
    end)
end

local function addSlider(page, label, configKey, minVal, maxVal, step, onChanged)
    local card = Instance.new("Frame")
    card.Size = UDim2.new(1, 0, 0, 48)
    card.BackgroundColor3 = MONO.Card
    card.Parent = page
    makeCorner(card, 5)
    makeStroke(card, MONO.Border, 1)

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(10, 4)
    lbl.Size = UDim2.new(0.65, 0, 0, 18)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = MONO.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = label
    lbl.Parent = card

    local valLbl = Instance.new("TextLabel")
    valLbl.BackgroundTransparency = 1
    valLbl.Position = UDim2.new(0.65, 0, 0, 4)
    valLbl.Size = UDim2.new(0.35, -10, 0, 18)
    valLbl.Font = Enum.Font.Code
    valLbl.TextSize = 11
    valLbl.TextColor3 = MONO.White
    valLbl.TextXAlignment = Enum.TextXAlignment.Right
    valLbl.Parent = card

    local bar = Instance.new("Frame")
    bar.Position = UDim2.new(0, 10, 0, 30)
    bar.Size = UDim2.new(1, -20, 0, 8)
    bar.BackgroundColor3 = MONO.Bg
    bar.BorderSizePixel = 0
    bar.Parent = card
    makeCorner(bar, 4)
    makeStroke(bar, MONO.Border, 1)

    local fill = Instance.new("Frame")
    fill.BackgroundColor3 = MONO.White
    fill.BorderSizePixel = 0
    fill.Parent = bar
    makeCorner(fill, 4)

    local function syncFromConfig()
        local rounded = math.floor((Config[configKey] / step) + 0.5) * step
        rounded = math.clamp(rounded, minVal, maxVal)
        Config[configKey] = rounded
        local pct = (rounded - minVal) / math.max(maxVal - minVal, 0.0001)
        fill.Size = UDim2.fromScale(pct, 1)
        valLbl.Text = (step < 1) and string.format("%.2f", rounded) or tostring(rounded)
    end
    syncFromConfig()
    table.insert(UiSyncCallbacks, syncFromConfig)

    local activeInput = nil
    local function updateFromInput(posX)
        local absPos = bar.AbsolutePosition.X
        local absSize = math.max(bar.AbsoluteSize.X, 1)
        local alpha = math.clamp((posX - absPos) / absSize, 0, 1)
        Config[configKey] = minVal + (maxVal - minVal) * alpha
        syncFromConfig()
        if onChanged then onChanged(Config[configKey]) end
    end

    addConn(bar.InputBegan, function(input)
        if not activeInput and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            activeInput = input
            page.ScrollingEnabled = false
            updateFromInput(input.Position.X)
        end
    end)
    addConn(UserInputService.InputChanged, function(input)
        if not activeInput then return end
        local isTouch = input.UserInputType == Enum.UserInputType.Touch
        local isMouse = input.UserInputType == Enum.UserInputType.MouseMovement and activeInput.UserInputType == Enum.UserInputType.MouseButton1
        if (isTouch and input == activeInput) or isMouse then
            updateFromInput(input.Position.X)
        end
    end)
    addConn(UserInputService.InputEnded, function(input)
        if activeInput and (input == activeInput or (activeInput.UserInputType == Enum.UserInputType.MouseButton1 and input.UserInputType == Enum.UserInputType.MouseButton1)) then
            activeInput = nil
            page.ScrollingEnabled = true
        end
    end)
end

local function addSelector(page, label, configKey, options)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = MONO.Card
    row.AutoButtonColor = false
    row.Text = ""
    row.Parent = page
    makeCorner(row, 5)
    makeStroke(row, MONO.Border, 1)

    local lbl = Instance.new("TextLabel")
    lbl.BackgroundTransparency = 1
    lbl.Position = UDim2.fromOffset(10, 0)
    lbl.Size = UDim2.new(0.55, 0, 1, 0)
    lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12
    lbl.TextColor3 = MONO.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Text = label
    lbl.Parent = row

    local val = Instance.new("TextLabel")
    val.BackgroundTransparency = 1
    val.Position = UDim2.new(0.55, 0, 0, 0)
    val.Size = UDim2.new(0.45, -10, 1, 0)
    val.Font = Enum.Font.Code
    val.TextSize = 11
    val.TextColor3 = MONO.White
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.Parent = row

    local function sync()
        val.Text = "< " .. tostring(Config[configKey]) .. " >"
    end
    sync()
    table.insert(UiSyncCallbacks, sync)

    addConn(row.MouseButton1Click, function()
        local cur = Config[configKey]
        local idx = 1
        for i, opt in ipairs(options) do
            if opt == cur then idx = i break end
        end
        Config[configKey] = options[(idx % #options) + 1]
        syncAllUiControls()
    end)
end

local function addActionButton(page, label, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = MONO.CardHover
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 12
    btn.TextColor3 = MONO.White
    btn.Text = label
    btn.Parent = page
    makeCorner(btn, 5)
    makeStroke(btn, MONO.White, 1)
    addConn(btn.MouseButton1Click, callback)
end

-- ============================================================================
-- POPULATE TABS
-- ============================================================================
local tabCombat = createTab("COMBAT")
local tabWeapon = createTab("WEAPON")
local tabEsp = createTab("ESP")
local tabWorld = createTab("WORLD")
local tabMove = createTab("MOVE")
local tabMisc = createTab("MISC")

-- COMBAT
addSection(tabCombat, "Quick Presets")
addActionButton(tabCombat, "PRESET: RAGE HvH (Max Kill)", function()
    Config.SilentAim = true
    Config.SilentNoSpread = true
    Config.HitboxMagnet = true
    Config.NoRecoil = true
    Config.NoSpread = true
    Config.InstantADS = true
    Config.ForceAuto = true
    Config.AimFOV = 260
    Config.WallCheck = true
    Config.BulletPrediction = true
    Config.BulletDropComp = true
    Config.BulletTracers = true
    Config.HitLogs = true
    Config.TargetHUD = true
    Config.ShowAimSnapline = true
    syncAllCachedWeapons()
    syncAllUiControls()
    pushHitLog("[OCEL] PRESET -> RAGE HvH APPLIED", true)
end)
addActionButton(tabCombat, "PRESET: LEGIT (Smooth Aim)", function()
    Config.SilentAim = false
    Config.SilentNoSpread = false
    Config.CameraAimbot = true
    Config.AimSmooth = 7
    Config.AimFOV = 110
    Config.NoRecoil = true
    Config.NoSpread = false
    Config.HitboxExpander = false
    Config.ShowAimSnapline = false
    restoreAllHitboxes()
    syncAllCachedWeapons()
    syncAllUiControls()
    pushHitLog("[OCEL] PRESET -> LEGIT APPLIED", false)
end)

addSection(tabCombat, "Aim & Rage")
addToggle(tabCombat, "Silent Aim (CSC + Hook)", "SilentAim")
addToggle(tabCombat, "Server No-Spread Invert", "SilentNoSpread")
addToggle(tabCombat, "Show Aim Snapline", "ShowAimSnapline")
addToggle(tabCombat, "Camera Aimbot (Smooth)", "CameraAimbot")
addToggle(tabCombat, "Triggerbot", "Triggerbot")

addSection(tabCombat, "Melee & Farm Aura")
addToggle(tabCombat, "Melee Aura (PvP / Sentinels)", "MeleeAura")
addToggle(tabCombat, "Auto-Swing Melee", "AutoSwingMelee")
addToggle(tabCombat, "Farm Aura (Trees / Ores)", "FarmAura")
addToggle(tabCombat, "Auto-Swing Farm", "AutoSwingFarm")
addSlider(tabCombat, "Melee Aura Range", "MeleeRange", 6, 30, 1)

addSection(tabCombat, "Hitbox Expander + Server Magnet")
addToggle(tabCombat, "Expand Enemy Hitbox", "HitboxExpander", function(on)
    if not on then restoreAllHitboxes() end
end)
addToggle(tabCombat, "Magnet Server Reg (On Hitbox)", "HitboxMagnet")
addSelector(tabCombat, "Hitbox Part", "HitboxPart", { "Head", "HumanoidRootPart" })
addSlider(tabCombat, "Hitbox Size", "HitboxSize", 2, 18, 1)
addSlider(tabCombat, "Hitbox Transparency", "HitboxTransparency", 0, 1, 0.05)

addSection(tabCombat, "Targeting & Ballistics")
addSelector(tabCombat, "Target Type", "TargetMode", { "Players", "Sentinels", "Both" })
addSelector(tabCombat, "Aim Bone", "AimPart", { "Head", "HumanoidRootPart", "Closest" })
addSlider(tabCombat, "FOV Radius (px)", "AimFOV", 30, 500, 5)
addToggle(tabCombat, "Show FOV Circle", "ShowFOV")
addSlider(tabCombat, "Camera Smooth", "AimSmooth", 1, 20, 1)
addToggle(tabCombat, "Wall Check", "WallCheck")
addToggle(tabCombat, "Team / Clan Check", "TeamCheck")
addToggle(tabCombat, "Ignore Admin Invisible", "IgnoreAdminInvis")
addToggle(tabCombat, "Velocity Prediction", "BulletPrediction")
addToggle(tabCombat, "Bullet Drop Comp", "BulletDropComp")

-- WEAPON
addSection(tabWeapon, "Gun Overrides")
addToggle(tabWeapon, "No Recoil", "NoRecoil", syncAllCachedWeapons)
addToggle(tabWeapon, "No Spread (Client)", "NoSpread", syncAllCachedWeapons)
addToggle(tabWeapon, "Instant ADS", "InstantADS", syncAllCachedWeapons)
addToggle(tabWeapon, "Unlock Full Auto", "ForceAuto", syncAllCachedWeapons)
addToggle(tabWeapon, "Rapid Fire (RPM Mult)", "RapidFire", syncAllCachedWeapons)
addSlider(tabWeapon, "FireRate Multiplier", "FireRateMult", 1, 2.5, 0.05)
addToggle(tabWeapon, "Fast Reload (Client)", "FastReload", syncAllCachedWeapons)
addToggle(tabWeapon, "Disable Local Bullet Drop", "NoBulletDropLocal", syncAllCachedWeapons)
addSection(tabWeapon, "Melee Overrides")
addToggle(tabWeapon, "Fast Hammer Swing", "FastMelee", syncAllCachedWeapons)
addSlider(tabWeapon, "Hammer Speed Mult", "MeleeSpeedMult", 1, 2.5, 0.1)

-- ESP & TRACERS
addSection(tabEsp, "Player ESP")
addToggle(tabEsp, "Enable Player ESP", "EspEnabled")
addToggle(tabEsp, "Boxes", "EspBoxes")
addSelector(tabEsp, "Box Style", "EspBoxStyle", { "Corner", "Full" })
addToggle(tabEsp, "Anatomical Skeleton", "EspSkeleton")
addToggle(tabEsp, "Joint Dots (Elbows/Knees)", "EspJointDots")
addToggle(tabEsp, "Head Dot", "EspHeadDot")
addToggle(tabEsp, "Health Bar", "EspHealth")
addToggle(tabEsp, "Name & Admin Tag", "EspNames")
addToggle(tabEsp, "Equipped Weapon", "EspWeapon")
addToggle(tabEsp, "Threat Gear Scanner (C4/SR)", "EspShowGear")
addToggle(tabEsp, "Distance & HP", "EspDistance")
addToggle(tabEsp, "Snapline Tracers", "EspTracers")
addToggle(tabEsp, "Chams (Highlight)", "EspChams")
addToggle(tabEsp, "Offscreen FOV Arrows", "OffscreenArrows")
addToggle(tabEsp, "Hide Teammates / Clan", "EspTeamCheck")
addSlider(tabEsp, "ESP Max Distance", "EspMaxDist", 100, 2500, 50)

addSection(tabEsp, "3D Tracers & HUD")
addToggle(tabEsp, "My 3D Bullet Tracers", "BulletTracers")
addToggle(tabEsp, "Enemy 3D Bullet Tracers", "EnemyTracers")
addToggle(tabEsp, "3D Hit Impact Markers", "ImpactMarkers")
addSlider(tabEsp, "Tracer Lifetime (s)", "TracerLifetime", 0.2, 2.5, 0.1)
addSlider(tabEsp, "Tracer Width", "TracerWidth", 0.05, 0.4, 0.02)
addToggle(tabEsp, "2D Monochrome Radar", "RadarEnabled")
addSlider(tabEsp, "Radar Range (studs)", "RadarRange", 80, 600, 20)
addToggle(tabEsp, "Hit Logs (Headshot/Kill)", "HitLogs")
addToggle(tabEsp, "Custom Hit Sound", "CustomHitSound")
addToggle(tabEsp, "Target HUD", "TargetHUD")
addToggle(tabEsp, "Admin Online Alert", "AdminAlert")
addToggle(tabEsp, "Turret Range Alert (<125m)", "TurretAlert")
addToggle(tabEsp, "Custom Crosshair", "CustomCrosshair")

-- WORLD
addSection(tabWorld, "Loot & Base ESP")
addToggle(tabWorld, "Monument Loot Boxes", "WorldLootBoxes")
addToggle(tabWorld, "Dropped Items (Pickups)", "WorldDroppedItems")
addToggle(tabWorld, "Containers & Loot Bags", "WorldContainers")
addToggle(tabWorld, "Ores (Iron / Nitrate / Stone)", "WorldOres")
addToggle(tabWorld, "Sentinels (Troops / Drones)", "WorldSentinels")
addToggle(tabWorld, "Helicopters", "WorldHelicopters")
addToggle(tabWorld, "Furnaces", "WorldFurnaces")
addToggle(tabWorld, "Deployables (Turrets/Pads)", "WorldDeployables")
addToggle(tabWorld, "Territory Flags / Cores", "WorldFlags")
addSlider(tabWorld, "World ESP Range", "WorldMaxDist", 100, 1500, 25)

-- MOVEMENT
addSection(tabMove, "Anti-Rubberband Movement")
addToggle(tabMove, "Speed Hack", "SpeedEnabled")
addSelector(tabMove, "Speed Mode", "SpeedMode", { "Velocity", "Pulse", "WalkSpeed", "CFrame" })
addSlider(tabMove, "Speed (<=22 No-TP)", "SpeedValue", 16, 40, 0.25)
addToggle(tabMove, "Slide Boost", "SlideBoost")
addSlider(tabMove, "Slide Boost Mult", "SlideBoostMult", 1, 2.0, 0.05)
addToggle(tabMove, "No Sentinel Daze Slow", "NoDaze")
addToggle(tabMove, "Auto Bhop", "Bhop")
addToggle(tabMove, "Infinite Jump", "InfJump")
addToggle(tabMove, "Low Gravity (Moon Jump)", "LowGravity", applyLowGravity)
addToggle(tabMove, "Mobile Fly (Thumbstick)", "FlyEnabled", function(on)
    if not on then cleanupFly() end
end)
addSlider(tabMove, "Fly Speed", "FlySpeed", 16, 70, 2)
addToggle(tabMove, "Noclip", "Noclip", function(on)
    if not on then restoreNoclip() end
end)
addSection(tabMove, "HvH / Survival")
addSelector(tabMove, "Anti-Aim Mode", "AntiAimMode", { "Off", "Spin", "Jitter", "Random" })
addSlider(tabMove, "Spin Speed", "AntiAimSpeed", 10, 100, 5)
addToggle(tabMove, "Fall Velocity Clamp", "FallClamp")

-- MISC
addSection(tabMisc, "3rd Person, Freecam & Camera")
addToggle(tabMisc, "Third Person (Arms Fixed)", "ThirdPerson", applyThirdPersonState)
addSlider(tabMisc, "3rd Person Distance", "ThirdPersonDist", 4, 22, 1)
addSlider(tabMisc, "Shoulder Offset X", "ThirdPersonOffsetX", -4, 4, 0.5)
addSlider(tabMisc, "Shoulder Offset Y", "ThirdPersonOffsetY", -2, 3, 0.25)
addToggle(tabMisc, "Freecam (Scout Bases)", "Freecam", applyFreecamState)
addSlider(tabMisc, "Freecam Speed", "FreecamSpeed", 20, 150, 5)
addToggle(tabMisc, "Custom Camera FOV", "CustomFOVEnabled", function(on)
    if not on and Camera then Camera.FieldOfView = 70 end
end)
addSlider(tabMisc, "FOV Angle", "CustomFOV", 70, 120, 1)
addToggle(tabMisc, "No Camera Bob / Kick", "NoCameraBob")

addSection(tabMisc, "Automation & Visual Env")
addToggle(tabMisc, "Auto Bandage (Low HP)", "AutoBandage")
addSlider(tabMisc, "Auto Bandage HP <=", "AutoBandageHP", 20, 90, 5)
addToggle(tabMisc, "Auto Respawn (Random)", "AutoRespawn")
addToggle(tabMisc, "Auto Pickup Drops (<12m)", "AutoPickup")
addToggle(tabMisc, "Instant Interact (0s Hold)", "InstantPrompts", applyInstantPrompts)
addToggle(tabMisc, "Fullbright", "Fullbright", syncEnvironmentLighting)
addToggle(tabMisc, "Custom Time of Day", "CustomTimeEnabled", syncEnvironmentLighting)
addSlider(tabMisc, "Clock Time", "TimeOfDay", 0, 24, 0.5, syncEnvironmentLighting)
addToggle(tabMisc, "No Fog", "NoFog", syncEnvironmentLighting)
addToggle(tabMisc, "No Grass (Terrain)", "NoGrass", applyNoGrass)
addToggle(tabMisc, "Show Mobile Quick-Bar", "QuickBarEnabled", function(on)
    QuickBar.Visible = on
end)
addToggle(tabMisc, "Anti-AFK", "AntiAFK")

addSection(tabMisc, "Session Actions")
addActionButton(tabMisc, "FPS Boost (Strip Heavy FX)", function()
    Lighting.GlobalShadows = false
    for _, d in ipairs(workspace:GetDescendants()) do
        if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") then
            d.Enabled = false
        end
    end
    pushHitLog("[OCEL] FPS BOOST APPLIED", false)
end)
addActionButton(tabMisc, "Server Hop (New Server)", function()
    local ok, data = pcall(function()
        return HttpService:JSONDecode(game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=50"))
    end)
    if ok and data and type(data.data) == "table" then
        for _, srv in ipairs(data.data) do
            if srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 100) then
                TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, LocalPlayer)
                return
            end
        end
    end
    TeleportService:Teleport(game.PlaceId, LocalPlayer)
end)
addActionButton(tabMisc, "Rejoin Current Server", function()
    TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
end)
addActionButton(tabMisc, "Unload Ocel-Hub (Clean Exit)", function()
    if type(env.__OCEL_HUB_UNLOAD) == "function" then
        env.__OCEL_HUB_UNLOAD()
    end
end)

selectTab("COMBAT")

-- ============================================================================
-- CLEAN SHUTDOWN PATH
-- ============================================================================
env.__OCEL_HUB_UNLOAD = function()
    if State.Unloaded then
        return
    end
    State.Unloaded = true
    pcall(function() RunService:UnbindFromRenderStep(RENDER_BIND_NAME) end)

    if cscOk and type(CSC) == "table" and type(origGetDroneAimDirection) == "function" then
        CSC.GetDroneAimDirection = origGetDroneAimDirection
    end

    for _, conn in ipairs(State.Connections) do
        pcall(function() conn:Disconnect() end)
    end
    table.clear(State.Connections)

    pcall(restoreAllHitboxes)
    pcall(restoreAllWeapons)
    pcall(restoreThirdPersonArms)
    pcall(restoreNoclip)
    pcall(cleanupFly)
    pcall(function() applyInstantPrompts(false) end)
    pcall(function() applyNoGrass(false) end)
    pcall(function() applyLowGravity(false) end)
    pcall(function() if Config.Freecam then applyFreecamState(false) end end)
    pcall(function() applyThirdPersonState(false) end)

    Config.Fullbright = false
    Config.CustomTimeEnabled = false
    Config.NoFog = false
    pcall(syncEnvironmentLighting)

    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.AutoRotate = true
        hum.CameraOffset = Vector3.zero
    end
    if Config.CustomFOVEnabled and workspace.CurrentCamera then
        workspace.CurrentCamera.FieldOfView = 70
    end

    for plr in pairs(State.ChamsMap) do
        removeChams(plr)
    end
    pcall(function() OverlayGui:Destroy() end)
    pcall(function() MenuGui:Destroy() end)
    env.__OCEL_HUB_UNLOAD = nil
end
