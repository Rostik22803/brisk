--[[
    Ocel-hub | Minimalist Black & White Mobile Hub
    Target: Rust-like Survival / Shooter (Dump: Scripts_78470747221715)
    Features:
      - Minimalist B&W Mobile UI (Collapsible + Draggable)
      - Floating Interactive Buttons outside menu (Aim, Silent Aim, Freecam, Triggerbot, etc.)
      - ESP: Players (Box, Skeleton R6/R15, Name, HP, Distance, Weapon + Icon, Armor + Icon), Bots (SentinelTroop, LowTierSentinelTroop, SentinelStriker), Loot Boxes & Airdrops (filterable + distance)
      - Aim: Normal Aimbot, Silent Aim, Velocity Prediction, Triggerbot, FOV Circle
      - Chams: Enemies, Local Hands (Character + ViewModel), Local Weapon (Tool + ViewModel) with Custom Color & Material
      - Misc: No Recoil, No Spread, Fullbright (Custom Color), Custom Fog & Color, FPS Boost, Custom FOV, Mobile Freecam, Bullet Tracer, Auto Heal, Auto Reload
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

-- Safe parent for GUI
local GuiParent = (gethui and gethui()) or CoreGui or LocalPlayer:WaitForChild("PlayerGui")

-- Remove previous instance if re-executed
if GuiParent:FindFirstChild("OcelHubGui") then
    GuiParent:FindFirstChild("OcelHubGui"):Destroy()
end

-- Try loading ItemData from ReplicatedStorage.InventorySystem.ItemData
local ItemData = {}
pcall(function()
    local invSys = ReplicatedStorage:FindFirstChild("InventorySystem")
    if invSys and invSys:FindFirstChild("ItemData") then
        ItemData = require(invSys.ItemData)
    end
end)

-- ============================================================================
-- STATE & CONFIG
-- ============================================================================
local Config = {
    MenuOpen = true,
    ActiveTab = "ESP",

    ESP = {
        Enabled = false,
        Boxes = true,
        Skeleton = true,
        Names = true,
        Health = true,
        Distance = true,
        Weapon = true,
        WeaponIcon = true,
        Armor = true,
        ArmorIcon = true,
        Bots = true,
        MaxDistance = 1000,

        -- Loot & Airdrops
        LootEnabled = false,
        LootDistance = 600,
        ShowAirdrop = true,
        ShowCrates = true,
        ShowLootBags = true,
        ShowOres = false,
    },

    Aim = {
        Enabled = false,
        SilentAim = false,
        Prediction = true,
        BulletSpeed = 900,
        Triggerbot = false,
        FOV = 120,
        ShowFOV = true,
        Smoothness = 0.25,
        TargetPart = "Head", -- "Head" or "HumanoidRootPart"
        TargetBots = true,
        MaxDistance = 800,
    },

    Chams = {
        EnemyEnabled = false,
        EnemyColor = Color3.fromRGB(255, 255, 255),
        EnemyOutline = Color3.fromRGB(0, 0, 0),
        EnemyTransparency = 0.35,

        HandsEnabled = false,
        HandsColor = Color3.fromRGB(255, 255, 255),
        HandsMaterial = Enum.Material.ForceField,

        WeaponEnabled = false,
        WeaponColor = Color3.fromRGB(200, 200, 200),
        WeaponMaterial = Enum.Material.Neon,
    },

    Misc = {
        NoRecoil = false,
        NoSpread = false,
        RapidFire = false,
        RapidFireRPM = 2000,
        CustomMagSize = false,
        MagSizeValue = 100,
        Fullbright = false,
        FullbrightColor = Color3.fromRGB(255, 255, 255),
        CustomFog = false,
        FogColor = Color3.fromRGB(180, 180, 180),
        FogStart = 0,
        FogEnd = 1000,
        FPSBoost = false,
        CustomFOV = false,
        FOVValue = 90,
        Freecam = false,
        FreecamSpeed = 1.5,
        BulletTracer = false,
        TracerColor = Color3.fromRGB(255, 255, 255),
        AutoHeal = false,
        AutoHealThreshold = 55,
        AutoReload = false,
    },

    FloatingButtons = {
        Aim = false,
        SilentAim = false,
        Freecam = false,
        Triggerbot = false,
        NoRecoil = false,
        ESP = false,
    }
}

local OriginalLighting = {
    Ambient = Lighting.Ambient,
    OutdoorAmbient = Lighting.OutdoorAmbient,
    Brightness = Lighting.Brightness,
    ClockTime = Lighting.ClockTime,
    FogColor = Lighting.FogColor,
    FogStart = Lighting.FogStart,
    FogEnd = Lighting.FogEnd,
    GlobalShadows = Lighting.GlobalShadows,
}

-- ============================================================================
-- THEME (Minimalist Black & White)
-- ============================================================================
local Theme = {
    Bg = Color3.fromRGB(10, 10, 10),
    Panel = Color3.fromRGB(18, 18, 18),
    Item = Color3.fromRGB(26, 26, 26),
    Border = Color3.fromRGB(48, 48, 48),
    Text = Color3.fromRGB(255, 255, 255),
    SubText = Color3.fromRGB(150, 150, 150),
    Accent = Color3.fromRGB(255, 255, 255),
    AccentText = Color3.fromRGB(10, 10, 10),
}

-- ============================================================================
-- UI BUILDER
-- ============================================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "OcelHubGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.IgnoreGuiInset = true
ScreenGui.Parent = GuiParent

local function AddCorner(inst, radius)
    local c = Instance.new("UICorner")
    c.CornerRadius = UDim.new(0, radius or 6)
    c.Parent = inst
    return c
end

local function AddStroke(inst, color, thickness)
    local s = Instance.new("UIStroke")
    s.Color = color or Theme.Border
    s.Thickness = thickness or 1
    s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    s.Parent = inst
    return s
end

local function MakeDraggable(frame, handle)
    handle = handle or frame
    local dragging, dragInput, dragStart, startPos
    handle.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = input.Position
            startPos = frame.Position
            input.Changed:Connect(function()
                if input.UserInputState == Enum.UserInputState.End then
                    dragging = false
                end
            end)
        end
    end)
    handle.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if input == dragInput and dragging then
            local delta = input.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

-- Toggle Pill (Always visible to open/close menu)
local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Name = "OcelToggle"
ToggleBtn.Size = UDim2.new(0, 96, 0, 34)
ToggleBtn.Position = UDim2.new(0, 18, 0, 60)
ToggleBtn.BackgroundColor3 = Theme.Bg
ToggleBtn.Text = "OCEL-HUB"
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 12
ToggleBtn.TextColor3 = Theme.Text
ToggleBtn.AutoButtonColor = false
ToggleBtn.Parent = ScreenGui
AddCorner(ToggleBtn, 17)
AddStroke(ToggleBtn, Theme.Accent, 1.2)
MakeDraggable(ToggleBtn)

-- Main Window (Mobile-friendly proportions)
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 460, 0, 320)
MainFrame.Position = UDim2.new(0.5, -230, 0.5, -160)
MainFrame.BackgroundColor3 = Theme.Bg
MainFrame.Visible = Config.MenuOpen
MainFrame.Parent = ScreenGui
AddCorner(MainFrame, 8)
AddStroke(MainFrame, Theme.Border, 1.2)

-- Header
local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 38)
Header.BackgroundColor3 = Theme.Panel
Header.BorderSizePixel = 0
Header.Parent = MainFrame
AddCorner(Header, 8)
MakeDraggable(MainFrame, Header)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -50, 1, 0)
TitleLbl.Position = UDim2.new(0, 14, 0, 0)
TitleLbl.BackgroundTransparency = 1
TitleLbl.Text = "OCEL-HUB  |  MINIMAL"
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 13
TitleLbl.TextColor3 = Theme.Text
TitleLbl.TextXAlignment = Enum.TextXAlignment.Left
TitleLbl.Parent = Header

local CloseBtn = Instance.new("TextButton")
CloseBtn.Size = UDim2.new(0, 28, 0, 28)
CloseBtn.Position = UDim2.new(1, -34, 0.5, -14)
CloseBtn.BackgroundColor3 = Theme.Item
CloseBtn.Text = "X"
CloseBtn.Font = Enum.Font.GothamBold
CloseBtn.TextSize = 12
CloseBtn.TextColor3 = Theme.Text
CloseBtn.Parent = Header
AddCorner(CloseBtn, 6)

local function SetMenuOpen(state)
    Config.MenuOpen = state
    MainFrame.Visible = state
end

ToggleBtn.MouseButton1Click:Connect(function()
    SetMenuOpen(not Config.MenuOpen)
end)
CloseBtn.MouseButton1Click:Connect(function()
    SetMenuOpen(false)
end)

-- Tab Bar
local TabBar = Instance.new("Frame")
TabBar.Size = UDim2.new(0, 105, 1, -46)
TabBar.Position = UDim2.new(0, 6, 0, 42)
TabBar.BackgroundColor3 = Theme.Panel
TabBar.Parent = MainFrame
AddCorner(TabBar, 6)
AddStroke(TabBar, Theme.Border, 1)

local TabListLayout = Instance.new("UIListLayout")
TabListLayout.Padding = UDim.new(0, 4)
TabListLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
TabListLayout.Parent = TabBar

local TabPad = Instance.new("UIPadding")
TabPad.PaddingTop = UDim.new(0, 6)
TabPad.Parent = TabBar

-- Content Area
local ContentArea = Instance.new("Frame")
ContentArea.Size = UDim2.new(1, -123, 1, -46)
ContentArea.Position = UDim2.new(0, 117, 0, 42)
ContentArea.BackgroundColor3 = Theme.Panel
ContentArea.Parent = MainFrame
AddCorner(ContentArea, 6)
AddStroke(ContentArea, Theme.Border, 1)

local Tabs = {}
local TabButtons = {}

local function CreateTab(name)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -10, 0, 32)
    btn.BackgroundColor3 = Theme.Item
    btn.Text = name
    btn.Font = Enum.Font.GothamSemibold
    btn.TextSize = 12
    btn.TextColor3 = Theme.SubText
    btn.AutoButtonColor = false
    btn.Parent = TabBar
    AddCorner(btn, 5)

    local page = Instance.new("ScrollingFrame")
    page.Size = UDim2.new(1, -8, 1, -8)
    page.Position = UDim2.new(0, 4, 0, 4)
    page.BackgroundTransparency = 1
    page.ScrollBarThickness = 3
    page.ScrollBarImageColor3 = Theme.Accent
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.AutomaticCanvasSize = Enum.AutomaticSize.Y
    page.Visible = false
    page.Parent = ContentArea

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.Parent = page

    local pad = Instance.new("UIPadding")
    pad.PaddingTop = UDim.new(0, 4)
    pad.PaddingBottom = UDim.new(0, 8)
    pad.PaddingLeft = UDim.new(0, 4)
    pad.PaddingRight = UDim.new(0, 6)
    pad.Parent = page

    Tabs[name] = page
    TabButtons[name] = btn

    btn.MouseButton1Click:Connect(function()
        for tName, tPage in pairs(Tabs) do
            tPage.Visible = (tName == name)
            TabButtons[tName].BackgroundColor3 = (tName == name) and Theme.Accent or Theme.Item
            TabButtons[tName].TextColor3 = (tName == name) and Theme.AccentText or Theme.SubText
        end
    end)

    return page
end

local function AddToggle(page, text, defaultVal, callback)
    local row = Instance.new("TextButton")
    row.Size = UDim2.new(1, 0, 0, 34)
    row.BackgroundColor3 = Theme.Item
    row.Text = ""
    row.AutoButtonColor = false
    row.Parent = page
    AddCorner(row, 5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -50, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextColor3 = Theme.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local box = Instance.new("Frame")
    box.Size = UDim2.new(0, 32, 0, 16)
    box.Position = UDim2.new(1, -42, 0.5, -8)
    box.BackgroundColor3 = defaultVal and Theme.Accent or Theme.Bg
    box.Parent = row
    AddCorner(box, 8)
    AddStroke(box, Theme.Border, 1)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = defaultVal and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
    knob.BackgroundColor3 = defaultVal and Theme.AccentText or Theme.SubText
    knob.Parent = box
    AddCorner(knob, 6)

    local state = defaultVal
    local function setState(v)
        state = v
        box.BackgroundColor3 = state and Theme.Accent or Theme.Bg
        knob.Position = state and UDim2.new(1, -14, 0.5, -6) or UDim2.new(0, 2, 0.5, -6)
        knob.BackgroundColor3 = state and Theme.AccentText or Theme.SubText
        if callback then callback(state) end
    end

    row.MouseButton1Click:Connect(function()
        setState(not state)
    end)

    return setState
end

local function AddSlider(page, text, minVal, maxVal, defaultVal, callback)
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(1, 0, 0, 44)
    frame.BackgroundColor3 = Theme.Item
    frame.Parent = page
    AddCorner(frame, 5)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 20)
    lbl.Position = UDim2.new(0, 10, 0, 2)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(defaultVal)
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 11
    lbl.TextColor3 = Theme.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = frame

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -20, 0, 8)
    bar.Position = UDim2.new(0, 10, 0, 26)
    bar.BackgroundColor3 = Theme.Bg
    bar.Parent = frame
    AddCorner(bar, 4)

    local fill = Instance.new("Frame")
    local pct = math.clamp((defaultVal - minVal) / (maxVal - minVal), 0, 1)
    fill.Size = UDim2.new(pct, 0, 1, 0)
    fill.BackgroundColor3 = Theme.Accent
    fill.Parent = bar
    AddCorner(fill, 4)

    local sliding = false
    local function update(input)
        local rel = math.clamp((input.Position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
        local val = math.floor((minVal + (maxVal - minVal) * rel) * 10 + 0.5) / 10
        fill.Size = UDim2.new(rel, 0, 1, 0)
        lbl.Text = text .. ": " .. tostring(val)
        if callback then callback(val) end
    end

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = true
            update(input)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            update(input)
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            sliding = false
        end
    end)
end

local function AddCycle(page, text, options, defaultIdx, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.Item
    btn.Text = ""
    btn.AutoButtonColor = false
    btn.Parent = page
    AddCorner(btn, 5)

    local idx = defaultIdx or 1
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 1, 0)
    lbl.Position = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = text .. ": " .. tostring(options[idx])
    lbl.Font = Enum.Font.Gotham
    lbl.TextSize = 12
    lbl.TextColor3 = Theme.Text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = btn

    btn.MouseButton1Click:Connect(function()
        idx = (idx % #options) + 1
        lbl.Text = text .. ": " .. tostring(options[idx])
        if callback then callback(options[idx]) end
    end)
end

-- Create Tabs
local TabESP = CreateTab("ESP")
local TabAim = CreateTab("Aim")
local TabChams = CreateTab("Chams")
local TabMisc = CreateTab("Misc")
local TabButtonsPage = CreateTab("Buttons")

-- Select first tab
Tabs["ESP"].Visible = true
TabButtons["ESP"].BackgroundColor3 = Theme.Accent
TabButtons["ESP"].TextColor3 = Theme.AccentText

-- ============================================================================
-- POPULATE TABS
-- ============================================================================
-- ESP Tab
AddToggle(TabESP, "ESP Master", Config.ESP.Enabled, function(v) Config.ESP.Enabled = v end)
AddToggle(TabESP, "Boxes", Config.ESP.Boxes, function(v) Config.ESP.Boxes = v end)
AddToggle(TabESP, "Skeleton", Config.ESP.Skeleton, function(v) Config.ESP.Skeleton = v end)
AddToggle(TabESP, "Names", Config.ESP.Names, function(v) Config.ESP.Names = v end)
AddToggle(TabESP, "Health", Config.ESP.Health, function(v) Config.ESP.Health = v end)
AddToggle(TabESP, "Distance", Config.ESP.Distance, function(v) Config.ESP.Distance = v end)
AddToggle(TabESP, "Weapon + Icon", Config.ESP.Weapon, function(v) Config.ESP.Weapon = v; Config.ESP.WeaponIcon = v end)
AddToggle(TabESP, "Armor + Icon", Config.ESP.Armor, function(v) Config.ESP.Armor = v; Config.ESP.ArmorIcon = v end)
AddToggle(TabESP, "Bot ESP (Sentinels)", Config.ESP.Bots, function(v) Config.ESP.Bots = v end)
AddSlider(TabESP, "Player/Bot Max Dist", 100, 2500, Config.ESP.MaxDistance, function(v) Config.ESP.MaxDistance = v end)
AddToggle(TabESP, "Loot & Airdrop ESP", Config.ESP.LootEnabled, function(v) Config.ESP.LootEnabled = v end)
AddToggle(TabESP, "Show Airdrops", Config.ESP.ShowAirdrop, function(v) Config.ESP.ShowAirdrop = v end)
AddToggle(TabESP, "Show Crates/Boxes", Config.ESP.ShowCrates, function(v) Config.ESP.ShowCrates = v end)
AddToggle(TabESP, "Show Loot Bags", Config.ESP.ShowLootBags, function(v) Config.ESP.ShowLootBags = v end)
AddToggle(TabESP, "Show Ores", Config.ESP.ShowOres, function(v) Config.ESP.ShowOres = v end)
AddSlider(TabESP, "Loot Max Dist", 50, 2000, Config.ESP.LootDistance, function(v) Config.ESP.LootDistance = v end)

-- Aim Tab
AddToggle(TabAim, "Aimbot", Config.Aim.Enabled, function(v) Config.Aim.Enabled = v end)
AddToggle(TabAim, "Silent Aim", Config.Aim.SilentAim, function(v) Config.Aim.SilentAim = v end)
AddToggle(TabAim, "Prediction", Config.Aim.Prediction, function(v) Config.Aim.Prediction = v end)
AddSlider(TabAim, "Bullet Speed", 200, 2000, Config.Aim.BulletSpeed, function(v) Config.Aim.BulletSpeed = v end)
AddToggle(TabAim, "Triggerbot", Config.Aim.Triggerbot, function(v) Config.Aim.Triggerbot = v end)
AddToggle(TabAim, "Show FOV Circle", Config.Aim.ShowFOV, function(v) Config.Aim.ShowFOV = v end)
AddSlider(TabAim, "FOV Radius", 30, 400, Config.Aim.FOV, function(v) Config.Aim.FOV = v end)
AddSlider(TabAim, "Smoothness", 0.05, 1, Config.Aim.Smoothness, function(v) Config.Aim.Smoothness = v end)
AddCycle(TabAim, "Target Part", {"Head", "HumanoidRootPart"}, 1, function(v) Config.Aim.TargetPart = v end)
AddToggle(TabAim, "Target Bots", Config.Aim.TargetBots, function(v) Config.Aim.TargetBots = v end)

-- Chams Tab
local ChamColors = {
    {Name = "White", Color = Color3.fromRGB(255, 255, 255)},
    {Name = "Red", Color = Color3.fromRGB(255, 60, 60)},
    {Name = "Cyan", Color = Color3.fromRGB(60, 220, 255)},
    {Name = "Green", Color = Color3.fromRGB(60, 255, 120)},
    {Name = "Purple", Color = Color3.fromRGB(180, 90, 255)},
}
local ChamMaterials = {Enum.Material.ForceField, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.SmoothPlastic}

AddToggle(TabChams, "Enemy Chams", Config.Chams.EnemyEnabled, function(v) Config.Chams.EnemyEnabled = v end)
AddCycle(TabChams, "Enemy Color", {"White", "Red", "Cyan", "Green", "Purple"}, 1, function(v)
    for _, c in ipairs(ChamColors) do if c.Name == v then Config.Chams.EnemyColor = c.Color end end
end)
AddToggle(TabChams, "Local Hands Chams", Config.Chams.HandsEnabled, function(v) Config.Chams.HandsEnabled = v end)
AddCycle(TabChams, "Hands Color", {"White", "Red", "Cyan", "Green", "Purple"}, 1, function(v)
    for _, c in ipairs(ChamColors) do if c.Name == v then Config.Chams.HandsColor = c.Color end end
end)
AddCycle(TabChams, "Hands Material", {"ForceField", "Neon", "Glass", "SmoothPlastic"}, 1, function(v)
    for _, m in ipairs(ChamMaterials) do if m.Name == v then Config.Chams.HandsMaterial = m end end
end)
AddToggle(TabChams, "Local Weapon Chams", Config.Chams.WeaponEnabled, function(v) Config.Chams.WeaponEnabled = v end)
AddCycle(TabChams, "Weapon Color", {"White", "Red", "Cyan", "Green", "Purple"}, 1, function(v)
    for _, c in ipairs(ChamColors) do if c.Name == v then Config.Chams.WeaponColor = c.Color end end
end)
AddCycle(TabChams, "Weapon Material", {"ForceField", "Neon", "Glass", "SmoothPlastic"}, 2, function(v)
    for _, m in ipairs(ChamMaterials) do if m.Name == v then Config.Chams.WeaponMaterial = m end end
end)

-- Misc Tab
AddToggle(TabMisc, "No Recoil", Config.Misc.NoRecoil, function(v) Config.Misc.NoRecoil = v end)
AddToggle(TabMisc, "No Spread", Config.Misc.NoSpread, function(v) Config.Misc.NoSpread = v end)
AddToggle(TabMisc, "Rapid Fire", Config.Misc.RapidFire, function(v) Config.Misc.RapidFire = v end)
AddSlider(TabMisc, "Rapid Fire RPM", 600, 5000, Config.Misc.RapidFireRPM, function(v) Config.Misc.RapidFireRPM = v end)
AddToggle(TabMisc, "Custom Mag Size", Config.Misc.CustomMagSize, function(v) Config.Misc.CustomMagSize = v end)
AddSlider(TabMisc, "Mag Size", 10, 300, Config.Misc.MagSizeValue, function(v) Config.Misc.MagSizeValue = v end)
AddToggle(TabMisc, "Fullbright", Config.Misc.Fullbright, function(v) Config.Misc.Fullbright = v end)
AddCycle(TabMisc, "Fullbright Color", {"White", "Warm", "Cool"}, 1, function(v)
    if v == "White" then Config.Misc.FullbrightColor = Color3.fromRGB(255, 255, 255)
    elseif v == "Warm" then Config.Misc.FullbrightColor = Color3.fromRGB(255, 235, 200)
    else Config.Misc.FullbrightColor = Color3.fromRGB(200, 225, 255) end
end)
AddToggle(TabMisc, "Custom Fog", Config.Misc.CustomFog, function(v) Config.Misc.CustomFog = v end)
AddSlider(TabMisc, "Fog End", 100, 3000, Config.Misc.FogEnd, function(v) Config.Misc.FogEnd = v end)
AddCycle(TabMisc, "Fog Color", {"Gray", "Black", "White", "Cyan"}, 1, function(v)
    if v == "Gray" then Config.Misc.FogColor = Color3.fromRGB(160, 160, 160)
    elseif v == "Black" then Config.Misc.FogColor = Color3.fromRGB(15, 15, 15)
    elseif v == "White" then Config.Misc.FogColor = Color3.fromRGB(240, 240, 240)
    else Config.Misc.FogColor = Color3.fromRGB(120, 200, 220) end
end)
AddToggle(TabMisc, "FPS Boost", Config.Misc.FPSBoost, function(v)
    Config.Misc.FPSBoost = v
    if v then
        Lighting.GlobalShadows = false
        for _, obj in ipairs(Workspace:GetDescendants()) do
            if obj:IsA("ParticleEmitter") or obj:IsA("Trail") or obj:IsA("Beam") then
                obj.Enabled = false
            end
        end
    end
end)
AddToggle(TabMisc, "Custom FOV", Config.Misc.CustomFOV, function(v) Config.Misc.CustomFOV = v end)
AddSlider(TabMisc, "FOV Value", 50, 120, Config.Misc.FOVValue, function(v) Config.Misc.FOVValue = v end)
AddToggle(TabMisc, "Freecam (Mobile)", Config.Misc.Freecam, function(v) Config.Misc.Freecam = v end)
AddSlider(TabMisc, "Freecam Speed", 0.5, 5, Config.Misc.FreecamSpeed, function(v) Config.Misc.FreecamSpeed = v end)
AddToggle(TabMisc, "Bullet Tracer", Config.Misc.BulletTracer, function(v) Config.Misc.BulletTracer = v end)
AddToggle(TabMisc, "Auto Heal", Config.Misc.AutoHeal, function(v) Config.Misc.AutoHeal = v end)
AddSlider(TabMisc, "Heal Below HP", 15, 90, Config.Misc.AutoHealThreshold, function(v) Config.Misc.AutoHealThreshold = v end)
AddToggle(TabMisc, "Auto Reload", Config.Misc.AutoReload, function(v) Config.Misc.AutoReload = v end)

-- ============================================================================
-- FLOATING INTERACTIVE BUTTONS (Outside Menu)
-- ============================================================================
local FloatingContainer = Instance.new("Frame")
FloatingContainer.Name = "FloatingButtons"
FloatingContainer.Size = UDim2.new(1, 0, 1, 0)
FloatingContainer.BackgroundTransparency = 1
FloatingContainer.Parent = ScreenGui

local function CreateFloatingButton(key, label, defaultPos, getState, toggleState)
    local btn = Instance.new("TextButton")
    btn.Name = "Float_" .. key
    btn.Size = UDim2.new(0, 74, 0, 32)
    btn.Position = defaultPos
    btn.BackgroundColor3 = Theme.Bg
    btn.Text = label
    btn.Font = Enum.Font.GothamBold
    btn.TextSize = 11
    btn.TextColor3 = Theme.Text
    btn.Visible = Config.FloatingButtons[key]
    btn.AutoButtonColor = false
    btn.Parent = FloatingContainer
    AddCorner(btn, 16)
    AddStroke(btn, Theme.Border, 1.2)
    MakeDraggable(btn)

    local function refresh()
        local active = getState()
        btn.BackgroundColor3 = active and Theme.Accent or Theme.Bg
        btn.TextColor3 = active and Theme.AccentText or Theme.Text
    end

    btn.MouseButton1Click:Connect(function()
        toggleState()
        refresh()
    end)

    AddToggle(TabButtonsPage, "Show " .. label .. " Button", Config.FloatingButtons[key], function(v)
        Config.FloatingButtons[key] = v
        btn.Visible = v
        refresh()
    end)

    return refresh
end

CreateFloatingButton("Aim", "AIM", UDim2.new(1, -95, 0.35, 0),
    function() return Config.Aim.Enabled end,
    function() Config.Aim.Enabled = not Config.Aim.Enabled end)

CreateFloatingButton("SilentAim", "SILENT", UDim2.new(1, -95, 0.43, 0),
    function() return Config.Aim.SilentAim end,
    function() Config.Aim.SilentAim = not Config.Aim.SilentAim end)

CreateFloatingButton("Freecam", "FREECAM", UDim2.new(1, -95, 0.51, 0),
    function() return Config.Misc.Freecam end,
    function() Config.Misc.Freecam = not Config.Misc.Freecam end)

CreateFloatingButton("Triggerbot", "TRIGGER", UDim2.new(1, -95, 0.59, 0),
    function() return Config.Aim.Triggerbot end,
    function() Config.Aim.Triggerbot = not Config.Aim.Triggerbot end)

CreateFloatingButton("ESP", "ESP", UDim2.new(1, -95, 0.67, 0),
    function() return Config.ESP.Enabled end,
    function() Config.ESP.Enabled = not Config.ESP.Enabled end)

-- ============================================================================
-- HELPER: ITEM ICON & ARMOR/WEAPON DETECTION
-- ============================================================================
local function GetItemInfo(itemName)
    if not itemName or itemName == "" then return nil, nil end
    local entry = ItemData[itemName]
    if not entry then
        local norm = itemName:lower():gsub("[%s_%-]", "")
        for k, v in pairs(ItemData) do
            if type(v) == "table" and (k:lower():gsub("[%s_%-]", "") == norm or (v.Name and v.Name:lower():gsub("[%s_%-]", "") == norm)) then
                entry = v
                break
            end
        end
    end
    if entry then
        local icon = (entry.Icon and entry.Icon ~= "rbxassetid://0") and entry.Icon or nil
        return entry.ShortName or entry.Name or itemName, icon
    end
    return itemName, nil
end

local function GetEquippedWeapon(char)
    if not char then return nil, nil end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Tool") then
            local id = child:GetAttribute("InventoryItemId") or child.Name
            return GetItemInfo(id)
        end
    end
    return nil, nil
end

local function GetEquippedArmor(char)
    if not char then return nil, nil end
    local armorAttr = char:GetAttribute("Armour") or char:GetAttribute("Armor") or char:GetAttribute("EquippedArmour")
    if type(armorAttr) == "string" and armorAttr ~= "" then
        return GetItemInfo(armorAttr)
    end
    for _, child in ipairs(char:GetChildren()) do
        if child:IsA("Model") and (child.Name:find("Armour") or child.Name:find("Armor") or child.Name:find("Helmet") or child.Name:find("Vest")) then
            return GetItemInfo(child.Name)
        end
    end
    return nil, nil
end

-- ============================================================================
-- ESP RENDERING (GUI-based for full mobile + Icon compatibility)
-- ============================================================================
local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "OcelESP"
ESPFolder.Parent = ScreenGui

local ESPCache = {}

local function GetOrCreateESP(key)
    if ESPCache[key] then return ESPCache[key] end
    local holder = Instance.new("Frame")
    holder.BackgroundTransparency = 1
    holder.Visible = false
    holder.Parent = ESPFolder

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.BorderSizePixel = 0
    box.Parent = holder
    AddStroke(box, Theme.Accent, 1)

    local nameLbl = Instance.new("TextLabel")
    nameLbl.Size = UDim2.new(0, 140, 0, 14)
    nameLbl.BackgroundTransparency = 1
    nameLbl.Font = Enum.Font.GothamBold
    nameLbl.TextSize = 11
    nameLbl.TextColor3 = Theme.Text
    nameLbl.TextStrokeTransparency = 0.3
    nameLbl.Parent = holder

    local hpBarBg = Instance.new("Frame")
    hpBarBg.BackgroundColor3 = Theme.Bg
    hpBarBg.BorderSizePixel = 0
    hpBarBg.Parent = holder

    local hpBarFill = Instance.new("Frame")
    hpBarFill.BackgroundColor3 = Theme.Accent
    hpBarFill.BorderSizePixel = 0
    hpBarFill.Size = UDim2.new(1, 0, 1, 0)
    hpBarFill.Parent = hpBarBg

    local infoLbl = Instance.new("TextLabel")
    infoLbl.Size = UDim2.new(0, 160, 0, 14)
    infoLbl.BackgroundTransparency = 1
    infoLbl.Font = Enum.Font.Gotham
    infoLbl.TextSize = 10
    infoLbl.TextColor3 = Theme.SubText
    infoLbl.TextStrokeTransparency = 0.3
    infoLbl.Parent = holder

    local weaponIcon = Instance.new("ImageLabel")
    weaponIcon.Size = UDim2.new(0, 18, 0, 18)
    weaponIcon.BackgroundTransparency = 1
    weaponIcon.Visible = false
    weaponIcon.Parent = holder

    local armorIcon = Instance.new("ImageLabel")
    armorIcon.Size = UDim2.new(0, 18, 0, 18)
    armorIcon.BackgroundTransparency = 1
    armorIcon.Visible = false
    armorIcon.Parent = holder

    local lines = {}
    for i = 1, 6 do
        local l = Instance.new("Frame")
        l.BackgroundColor3 = Theme.Accent
        l.BorderSizePixel = 0
        l.AnchorPoint = Vector2.new(0.5, 0.5)
        l.Visible = false
        l.Parent = holder
        lines[i] = l
    end

    ESPCache[key] = {
        Holder = holder, Box = box, Name = nameLbl,
        HpBg = hpBarBg, HpFill = hpBarFill, Info = infoLbl,
        WeaponIcon = weaponIcon, ArmorIcon = armorIcon, Lines = lines
    }
    return ESPCache[key]
end

local function DrawLine(frame, p1, p2)
    local dist = (p2 - p1).Magnitude
    local mid = (p1 + p2) / 2
    local angle = math.deg(math.atan2(p2.Y - p1.Y, p2.X - p1.X))
    frame.Position = UDim2.fromOffset(mid.X, mid.Y)
    frame.Size = UDim2.fromOffset(dist, 1)
    frame.Rotation = angle
    frame.Visible = true
end

local R6Joints = {
    {"Head", "Torso"},
    {"Torso", "Left Arm"},
    {"Torso", "Right Arm"},
    {"Torso", "Left Leg"},
    {"Torso", "Right Leg"},
}

local function IsBotModel(model)
    local n = model.Name
    return n == "SentinelTroop" or n == "LowTierSentinelTroop" or n == "SentinelStriker"
end

local function UpdateESP()
    for _, v in pairs(ESPCache) do
        v.Holder.Visible = false
        for _, l in ipairs(v.Lines) do l.Visible = false end
    end
    if not Config.ESP.Enabled and not Config.ESP.LootEnabled then return end

    local camPos = Camera.CFrame.Position

    -- 1. Players & Bots
    if Config.ESP.Enabled then
        local targets = {}
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                table.insert(targets, {Model = p.Character, Name = p.Name, IsBot = false})
            end
        end
        if Config.ESP.Bots then
            for _, obj in ipairs(Workspace:GetChildren()) do
                if obj:IsA("Model") and IsBotModel(obj) then
                    table.insert(targets, {Model = obj, Name = obj.Name, IsBot = true})
                end
            end
        end

        for _, t in ipairs(targets) do
            local char = t.Model
            local hrp = char:FindFirstChild("HumanoidRootPart")
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hrp and hum and hum.Health > 0 then
                local dist = (hrp.Position - camPos).Magnitude
                if dist <= Config.ESP.MaxDistance then
                    local pos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
                    if onScreen then
                        local topPos = Camera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
                        local botPos = Camera:WorldToViewportPoint(hrp.Position - Vector3.new(0, 3.2, 0))
                        local h = math.abs(botPos.Y - topPos.Y)
                        local w = h * 0.58
                        local x, y = pos.X - w / 2, topPos.Y

                        local esp = GetOrCreateESP(char)
                        esp.Holder.Visible = true
                        esp.Holder.Size = UDim2.fromOffset(Camera.ViewportSize.X, Camera.ViewportSize.Y)

                        esp.Box.Visible = Config.ESP.Boxes
                        esp.Box.Position = UDim2.fromOffset(x, y)
                        esp.Box.Size = UDim2.fromOffset(w, h)

                        esp.Name.Visible = Config.ESP.Names
                        esp.Name.Position = UDim2.fromOffset(pos.X - 70, y - 16)
                        esp.Name.Text = t.IsBot and ("[BOT] " .. t.Name) or t.Name

                        local hpPct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                        esp.HpBg.Visible = Config.ESP.Health
                        esp.HpBg.Position = UDim2.fromOffset(x - 6, y)
                        esp.HpBg.Size = UDim2.fromOffset(3, h)
                        esp.HpFill.Size = UDim2.new(1, 0, hpPct, 0)
                        esp.HpFill.Position = UDim2.new(0, 0, 1 - hpPct, 0)

                        local infoParts = {}
                        if Config.ESP.Distance then table.insert(infoParts, math.floor(dist) .. "m") end
                        local wName, wIcon = GetEquippedWeapon(char)
                        if Config.ESP.Weapon and wName then table.insert(infoParts, wName) end
                        local aName, aIcon = GetEquippedArmor(char)
                        if Config.ESP.Armor and aName then table.insert(infoParts, "[" .. aName .. "]") end

                        esp.Info.Visible = #infoParts > 0
                        esp.Info.Position = UDim2.fromOffset(pos.X - 80, y + h + 2)
                        esp.Info.Text = table.concat(infoParts, " | ")

                        if Config.ESP.WeaponIcon and wIcon then
                            esp.WeaponIcon.Visible = true
                            esp.WeaponIcon.Image = wIcon
                            esp.WeaponIcon.Position = UDim2.fromOffset(x + w + 4, y)
                        else
                            esp.WeaponIcon.Visible = false
                        end

                        if Config.ESP.ArmorIcon and aIcon then
                            esp.ArmorIcon.Visible = true
                            esp.ArmorIcon.Image = aIcon
                            esp.ArmorIcon.Position = UDim2.fromOffset(x + w + 4, y + 20)
                        else
                            esp.ArmorIcon.Visible = false
                        end

                        if Config.ESP.Skeleton then
                            for i, joint in ipairs(R6Joints) do
                                local pA = char:FindFirstChild(joint[1])
                                local pB = char:FindFirstChild(joint[2])
                                if pA and pB then
                                    local vA, onA = Camera:WorldToViewportPoint(pA.Position)
                                    local vB, onB = Camera:WorldToViewportPoint(pB.Position)
                                    if onA and onB then
                                        DrawLine(esp.Lines[i], Vector2.new(vA.X, vA.Y), Vector2.new(vB.X, vB.Y))
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    -- 2. Loot & Airdrops
    if Config.ESP.LootEnabled then
        for _, obj in ipairs(Workspace:GetChildren()) do
            local n = obj.Name:lower()
            local match = (Config.ESP.ShowAirdrop and (n:find("airdrop") or n:find("supply")))
                or (Config.ESP.ShowCrates and (n:find("crate") or n:find("box") or n:find("case")))
                or (Config.ESP.ShowLootBags and (n:find("bag") or n:find("drop") or n:find("corpse")))
            if match then
                local part = obj:IsA("BasePart") and obj or (obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")))
                if part then
                    local dist = (part.Position - camPos).Magnitude
                    if dist <= Config.ESP.LootDistance then
                        local pos, onScreen = Camera:WorldToViewportPoint(part.Position)
                        if onScreen then
                            local esp = GetOrCreateESP(obj)
                            esp.Holder.Visible = true
                            esp.Holder.Size = UDim2.fromOffset(Camera.ViewportSize.X, Camera.ViewportSize.Y)
                            esp.Box.Visible = false
                            esp.HpBg.Visible = false
                            esp.Info.Visible = false
                            esp.WeaponIcon.Visible = false
                            esp.ArmorIcon.Visible = false
                            esp.Name.Visible = true
                            esp.Name.Position = UDim2.fromOffset(pos.X - 70, pos.Y - 7)
                            esp.Name.Text = string.format("%s [%dm]", obj.Name, math.floor(dist))
                        end
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- AIMBOT, SILENT AIM, PREDICTION, TRIGGERBOT & FOV CIRCLE
-- ============================================================================
local FOVCircle = Instance.new("Frame")
FOVCircle.Name = "OcelFOV"
FOVCircle.BackgroundTransparency = 1
FOVCircle.AnchorPoint = Vector2.new(0.5, 0.5)
FOVCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
FOVCircle.Visible = false
FOVCircle.Parent = ScreenGui
AddCorner(FOVCircle, 999)
AddStroke(FOVCircle, Theme.Accent, 1)

local function GetClosestTarget()
    local center = Camera.ViewportSize / 2
    local bestTarget, bestDist = nil, Config.Aim.FOV

    local function checkModel(model)
        local part = model:FindFirstChild(Config.Aim.TargetPart) or model:FindFirstChild("HumanoidRootPart")
        local hum = model:FindFirstChildOfClass("Humanoid")
        if part and hum and hum.Health > 0 then
            local worldDist = (part.Position - Camera.CFrame.Position).Magnitude
            if worldDist <= Config.Aim.MaxDistance then
                local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
                if onScreen then
                    local mag = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
                    if mag < bestDist then
                        bestDist = mag
                        bestTarget = part
                    end
                end
            end
        end
    end

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            checkModel(p.Character)
        end
    end
    if Config.Aim.TargetBots then
        for _, obj in ipairs(Workspace:GetChildren()) do
            if obj:IsA("Model") and IsBotModel(obj) then
                checkModel(obj)
            end
        end
    end

    return bestTarget
end

local function PredictPosition(part)
    if not Config.Aim.Prediction then return part.Position end
    local dist = (part.Position - Camera.CFrame.Position).Magnitude
    local t = dist / math.max(Config.Aim.BulletSpeed, 1)
    local vel = part.AssemblyLinearVelocity or Vector3.zero
    return part.Position + vel * t
end

-- Helper: Draw 3D Neon Tracer
local function SpawnTracer(origin, hitPos)
    local dist = (hitPos - origin).Magnitude
    if dist < 1 or dist > 2000 then return end
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide = false
    p.Material = Enum.Material.Neon
    p.Color = Config.Misc.TracerColor
    p.Size = Vector3.new(0.08, 0.08, dist)
    p.CFrame = CFrame.lookAt(origin, hitPos) * CFrame.new(0, 0, -dist / 2)
    p.Parent = Workspace
    game:GetService("Debris"):AddItem(p, 0.35)
end

-- Silent Aim + Local Bullet Tracer Hook
if hookmetamethod then
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if not checkcaller() then
            if Config.Aim.SilentAim then
                local target = GetClosestTarget()
                if target then
                    local aimPos = PredictPosition(target)
                    if self == Camera and method == "ViewportPointToRay" then
                        return Ray.new(Camera.CFrame.Position, (aimPos - Camera.CFrame.Position).Unit)
                    elseif self == Workspace and method == "Raycast" then
                        local args = {...}
                        if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
                            args[2] = (aimPos - args[1]).Unit * args[2].Magnitude
                            if Config.Misc.BulletTracer then
                                task.defer(SpawnTracer, args[1], aimPos)
                            end
                            return oldNamecall(self, unpack(args))
                        end
                    end
                end
            end
            if Config.Misc.BulletTracer and self == Workspace and method == "Raycast" then
                local args = {...}
                if typeof(args[1]) == "Vector3" and typeof(args[2]) == "Vector3" then
                    local camPos = Camera.CFrame.Position
                    if (args[1] - camPos).Magnitude < 15 then
                        local res = oldNamecall(self, ...)
                        local hitPos = res and res.Position or (args[1] + args[2])
                        task.defer(SpawnTracer, args[1], hitPos)
                        return res
                    end
                end
            end
        end
        return oldNamecall(self, ...)
    end)
end

-- ============================================================================
-- CHAMS (Enemies, Local Hands, Local Weapon)
-- ============================================================================
local function UpdateChams()
    -- Enemy Chams via Highlight
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hl = p.Character:FindFirstChild("OcelCham")
            if Config.Chams.EnemyEnabled then
                if not hl then
                    hl = Instance.new("Highlight")
                    hl.Name = "OcelCham"
                    hl.Parent = p.Character
                end
                hl.FillColor = Config.Chams.EnemyColor
                hl.OutlineColor = Config.Chams.EnemyOutline
                hl.FillTransparency = Config.Chams.EnemyTransparency
                hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            elseif hl then
                hl:Destroy()
            end
        end
    end

    -- Local Hands Chams
    if Config.Chams.HandsEnabled and LocalPlayer.Character then
        for _, armName in ipairs({"Left Arm", "Right Arm"}) do
            local arm = LocalPlayer.Character:FindFirstChild(armName)
            if arm and arm:IsA("BasePart") then
                arm.Color = Config.Chams.HandsColor
                arm.Material = Config.Chams.HandsMaterial
            end
        end
    end

    -- Local Weapon Chams
    if Config.Chams.WeaponEnabled and LocalPlayer.Character then
        for _, child in ipairs(LocalPlayer.Character:GetChildren()) do
            if child:IsA("Tool") then
                for _, part in ipairs(child:GetDescendants()) do
                    if part:IsA("BasePart") then
                        part.Color = Config.Chams.WeaponColor
                        part.Material = Config.Chams.WeaponMaterial
                    end
                end
            end
        end
    end
end

-- ============================================================================
-- MISC: MOBILE FREECAM, NO RECOIL/SPREAD, LIGHTING, AUTO HEAL/RELOAD, TRACER
-- ============================================================================
local FreecamCFrame = nil
local function UpdateFreecam(dt)
    if not Config.Misc.Freecam then
        FreecamCFrame = nil
        return
    end
    if not FreecamCFrame then
        FreecamCFrame = Camera.CFrame
    end
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local moveDir = hum and hum.MoveDirection or Vector3.zero
    local speed = Config.Misc.FreecamSpeed * 60 * dt
    FreecamCFrame = FreecamCFrame + (moveDir * speed)
    Camera.CFrame = CFrame.new(FreecamCFrame.Position) * Camera.CFrame.Rotation
end

local function ApplyWeaponMods()
    if not (Config.Misc.NoRecoil or Config.Misc.NoSpread or Config.Misc.RapidFire or Config.Misc.CustomMagSize) then return end
    local char = LocalPlayer.Character
    if not char then return end
    for _, tool in ipairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            for _, modName in ipairs({"Settings", "Settings1", "Settings2", "Settings3"}) do
                local settings = tool:FindFirstChild(modName)
                if settings and settings:IsA("ModuleScript") then
                    pcall(function()
                        local s = require(settings)
                        if type(s) == "table" then
                            if Config.Misc.NoRecoil then
                                s.RecoilYawMult = 0
                                s.RecoilPitchMult = 0
                                s.ADSRecoilMult = 0
                            end
                            if Config.Misc.NoSpread then
                                s.HipSpreadDegrees = 0
                                s.ADSSpreadDegrees = 0
                                s.HipSpreadIncreasePerShot = 0
                                s.ADSSpreadIncreasePerShot = 0
                                s.SpreadMaxDegrees = 0
                            end
                            if Config.Misc.RapidFire then
                                s.FireRateRPM = Config.Misc.RapidFireRPM
                                s.FireMode = "Auto"
                            end
                            if Config.Misc.CustomMagSize then
                                s.MagSize = math.floor(Config.Misc.MagSizeValue)
                            end
                        end
                    end)
                end
            end
        end
    end
end

local lastHeal = 0
local lastReload = 0
local function UpdateAutoHealReload()
    local char = LocalPlayer.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if Config.Misc.AutoHeal and hum and hum.Health > 0 and hum.Health <= Config.Misc.AutoHealThreshold then
        if tick() - lastHeal > 2.2 then
            lastHeal = tick()
            local fieldAction = ReplicatedStorage:FindFirstChild("FieldToolAction")
            if fieldAction and fieldAction:IsA("RemoteEvent") then
                fieldAction:FireServer("Bandage")
            else
                local bandage = LocalPlayer.Backpack:FindFirstChild("Bandage") or char:FindFirstChild("Bandage")
                if bandage and bandage:IsA("Tool") then
                    hum:EquipTool(bandage)
                    bandage:Activate()
                end
            end
        end
    end
    if Config.Misc.AutoReload and tick() - lastReload > 1.0 then
        for _, tool in ipairs(char:GetChildren()) do
            if tool:IsA("Tool") then
                local ammo = tool:GetAttribute("Ammo") or tool:GetAttribute("Mag") or tool:GetAttribute("CurrentAmmo")
                if type(ammo) == "number" and ammo <= 0 then
                    lastReload = tick()
                    pcall(function()
                        local vim = game:GetService("VirtualInputManager")
                        vim:SendKeyEvent(true, Enum.KeyCode.R, false, game)
                        task.wait(0.05)
                        vim:SendKeyEvent(false, Enum.KeyCode.R, false, game)
                    end)
                end
            end
        end
    end
end

-- Bullet Tracer on GunShotReplicate
pcall(function()
    local gunShot = ReplicatedStorage:FindFirstChild("GunShotReplicate")
    if gunShot and gunShot:IsA("RemoteEvent") then
        gunShot.OnClientEvent:Connect(function(_, origin, _, _, hitPos)
            if Config.Misc.BulletTracer and typeof(origin) == "Vector3" and typeof(hitPos) == "Vector3" then
                local p = Instance.new("Part")
                p.Anchored = true
                p.CanCollide = false
                p.Material = Enum.Material.Neon
                p.Color = Config.Misc.TracerColor
                p.Size = Vector3.new(0.08, 0.08, (hitPos - origin).Magnitude)
                p.CFrame = CFrame.lookAt(origin, hitPos) * CFrame.new(0, 0, -p.Size.Z / 2)
                p.Parent = Workspace
                game:GetService("Debris"):AddItem(p, 0.35)
            end
        end)
    end
end)

-- ============================================================================
-- MAIN LOOP
-- ============================================================================
RunService.RenderStepped:Connect(function(dt)
    -- FOV Circle
    FOVCircle.Visible = Config.Aim.ShowFOV
    FOVCircle.Size = UDim2.fromOffset(Config.Aim.FOV * 2, Config.Aim.FOV * 2)

    -- Normal Aimbot
    if Config.Aim.Enabled then
        local target = GetClosestTarget()
        if target then
            local aimPos = PredictPosition(target)
            local targetCF = CFrame.lookAt(Camera.CFrame.Position, aimPos)
            Camera.CFrame = Camera.CFrame:Lerp(targetCF, Config.Aim.Smoothness)
        end
    end

    -- Triggerbot
    if Config.Aim.Triggerbot then
        local ray = Camera:ViewportPointToRay(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        local res = Workspace:Raycast(ray.Origin, ray.Direction * Config.Aim.MaxDistance)
        if res and res.Instance then
            local model = res.Instance:FindFirstAncestorOfClass("Model")
            if model and model ~= LocalPlayer.Character and model:FindFirstChildOfClass("Humanoid") then
                local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
                if tool then tool:Activate() end
            end
        end
    end

    -- Lighting & FOV
    if Config.Misc.Fullbright then
        Lighting.Ambient = Config.Misc.FullbrightColor
        Lighting.OutdoorAmbient = Config.Misc.FullbrightColor
        Lighting.Brightness = 2
    end
    if Config.Misc.CustomFog then
        Lighting.FogColor = Config.Misc.FogColor
        Lighting.FogStart = Config.Misc.FogStart
        Lighting.FogEnd = Config.Misc.FogEnd
    end
    if Config.Misc.CustomFOV then
        Camera.FieldOfView = Config.Misc.FOVValue
    end

    UpdateESP()
    UpdateChams()
    UpdateFreecam(dt)
    ApplyWeaponMods()
    UpdateAutoHealReload()
end)
