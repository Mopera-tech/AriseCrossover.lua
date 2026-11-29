--[[
    Arise Crossover Hub
    Real Executor | Final Arise / Dragon Monarch Update
    Nov 2026 rewrite
]]

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UIS          = game:GetService("UserInputService")
local RS           = game:GetService("ReplicatedStorage")
local TS           = game:GetService("TeleportService")
local VIM          = game:GetService("VirtualInputManager")

local lp  = Players.LocalPlayer
local gui = lp:WaitForChild("PlayerGui")

-- ═══════════════════════════════════════
-- SETTINGS
-- ═══════════════════════════════════════
local S = {
    AutoFarm        = false,
    AutoArise       = false,
    AutoSell        = false,
    AutoDestroy     = false,
    AntiAFK         = false,
    AutoDungeon     = false,
    AutoRankUp      = false,
    AutoInfernal    = false,
    AutoBloodmoon   = false,
    AutoEclipse     = false,
    AutoArquiteto   = false,
    AutoDragon      = false,
    AutoRaid        = false,
    AutoQuest       = false,
    AutoCollectAFK  = false,
    AutoEnchant     = false,
    AutoInfuse      = false,
    Noclip          = false,
    SpeedHack       = false,
    SpeedValue      = 32,
    TargetRank      = "S",
    OpenKey         = Enum.KeyCode.RightShift,
}

local RANKS = {
    "E","D","C","B","A","S","SS","G","GM",
    "N","N+","HSR","HSR+","UGM","MR","MR+",
    "GR","GR+","GL","GL+","SM"
}

local RANK_COLORS = {
    E   = Color3.fromRGB(160,160,160),
    D   = Color3.fromRGB(80,200,80),
    C   = Color3.fromRGB(80,140,255),
    B   = Color3.fromRGB(180,80,255),
    A   = Color3.fromRGB(255,200,40),
    S   = Color3.fromRGB(255,120,30),
    SS  = Color3.fromRGB(255,60,60),
    G   = Color3.fromRGB(40,220,255),
    GM  = Color3.fromRGB(40,255,180),
    N   = Color3.fromRGB(200,40,255),
    ["N+"] = Color3.fromRGB(220,80,255),
    HSR = Color3.fromRGB(255,170,30),
    ["HSR+"] = Color3.fromRGB(255,190,60),
    UGM = Color3.fromRGB(60,160,255),
    MR  = Color3.fromRGB(255,60,120),
    ["MR+"] = Color3.fromRGB(255,80,140),
    GR  = Color3.fromRGB(255,210,60),
    ["GR+"] = Color3.fromRGB(255,225,90),
    GL  = Color3.fromRGB(160,255,160),
    ["GL+"] = Color3.fromRGB(180,255,200),
    SM  = Color3.fromRGB(180,80,255),
}

-- ═══════════════════════════════════════
-- CACHE / UTILS
-- ═══════════════════════════════════════
local CachedRemotes = {}
local function cacheRemotes()
    CachedRemotes = {}
    for _, v in ipairs(RS:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            local n = v.Name:lower()
            CachedRemotes[n] = v
        end
    end
end
cacheRemotes()

local function getRemote(kws)
    for _, kw in ipairs(kws) do
        local key = kw:lower()
        if CachedRemotes[key] then return CachedRemotes[key] end
        for name, rem in pairs(CachedRemotes) do
            if name:find(key, 1, true) then return rem end
        end
    end
end

local function getChar()
    return lp.Character
end

local function getHRP()
    local c = getChar()
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function getHum()
    local c = getChar()
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function safeTP(pos)
    local hrp = getHRP()
    if not hrp then return end
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3, 0))
end

local function isPlayerChar(model)
    for _, p in ipairs(Players:GetPlayers()) do
        if p.Character == model then return true end
    end
    return false
end

local function getAllMobs()
    local mobs = {}
    local char = getChar()
    local folder = workspace:FindFirstChild("Mobs")
        or workspace:FindFirstChild("Enemies")
        or workspace:FindFirstChild("Monsters")
        or workspace

    for _, v in ipairs(folder:GetDescendants()) do
        if v:IsA("Model") and v ~= char and not isPlayerChar(v) then
            local mhrp = v:FindFirstChild("HumanoidRootPart")
            local mhum = v:FindFirstChildOfClass("Humanoid")
            if mhrp and mhum and mhum.Health > 0 then
                table.insert(mobs, v)
            end
        end
    end
    return mobs
end

local function getNearestMob()
    local hrp = getHRP()
    if not hrp then return nil end
    local best, bd = nil, math.huge
    for _, mob in ipairs(getAllMobs()) do
        local mhrp = mob:FindFirstChild("HumanoidRootPart")
        if mhrp then
            local d = (hrp.Position - mhrp.Position).Magnitude
            if d < bd then
                best, bd = mob, d
            end
        end
    end
    return best
end

local function findPrompt(kws)
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            local a = (v.ActionText or ""):lower()
            local n = (v.Parent and v.Parent.Name or ""):lower()
            for _, kw in ipairs(kws) do
                local k = kw:lower()
                if a:find(k, 1, true) or n:find(k, 1, true) then
                    return v
                end
            end
        end
    end
end

local function findByName(kws)
    for _, v in ipairs(workspace:GetDescendants()) do
        local n = v.Name:lower()
        for _, kw in ipairs(kws) do
            if n:find(kw:lower(), 1, true) then
                return v
            end
        end
    end
end

local function firePrompt(pr)
    if not pr then return end
    pcall(function()
        fireproximityprompt(pr)
    end)
end

local function attackLoop(timeout)
    local t0 = tick()
    while tick() - t0 < (timeout or 12) do
        local hum = getHum()
        if not hum or hum.Health <= 0 then break end
        -- try common attack remotes
        local atk = getRemote({"attack", "hit", "swing", "combat", "damage"})
        if atk then
            pcall(function() atk:FireServer() end)
        end
        -- fallback: mouse click via VIM
        pcall(function()
            VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
            task.wait(0.05)
            VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
        end)
        task.wait(0.12)
    end
end

local function killNearest(flagKey)
    local mob = getNearestMob()
    if not mob then return false end
    local mhrp = mob:FindFirstChild("HumanoidRootPart")
    local mhum = mob:FindFirstChildOfClass("Humanoid")
    if not mhrp or not mhum then return false end

    safeTP(mhrp.Position)
    local t1 = tick()
    while mhum.Health > 0 and tick() - t1 < 18 do
        if flagKey and not S[flagKey] then break end
        local hrp = getHRP()
        if hrp and (hrp.Position - mhrp.Position).Magnitude > 10 then
            safeTP(mhrp.Position)
        end
        attackLoop(0.4)
        task.wait(0.05)
    end

    if S.AutoArise and mhum.Health <= 0 then
        local ar = getRemote({"arise", "awaken", "shadow"})
        if ar then
            pcall(function() ar:FireServer(mob) end)
        end
        task.wait(0.25)
    end
    return true
end

-- ═══════════════════════════════════════
-- LOOPS
-- ═══════════════════════════════════════
task.spawn(function()
    while true do
        task.wait(0.15)
        if not S.AutoFarm then continue end
        killNearest("AutoFarm")
    end
end)

task.spawn(function()
    while true do
        task.wait(4)
        if S.AutoSell then
            local r = getRemote({"sell", "vender", "sellshadow"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoDestroy then
            local r = getRemote({"destroy", "sacrifice", "break"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoCollectAFK then
            local r = getRemote({"claim", "collect", "afk", "reward"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoEnchant then
            local r = getRemote({"enchant"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoInfuse then
            local r = getRemote({"infus", "infuse", "forge"})
            if r then pcall(function() r:FireServer() end) end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(50)
        if not S.AntiAFK then continue end
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.05)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
    end
end)

-- Rank Up
task.spawn(function()
    while true do
        task.wait(3)
        if not S.AutoRankUp then continue end
        local pr = findPrompt({"rank", "rankup", "upgrade rank", "rank up"})
        if pr then
            local pp = pr.Parent
            local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
            if pos then safeTP(pos); task.wait(0.3) end
            firePrompt(pr)
        end
    end
end)

-- Noclip
local noclipConn
local function setNoclip(state)
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    if not state then return end
    noclipConn = RunService.Stepped:Connect(function()
        local c = getChar()
        if not c then return end
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") then
                p.CanCollide = false
            end
        end
    end)
end

-- Speed
RunService.Heartbeat:Connect(function()
    if not S.SpeedHack then return end
    local hum = getHum()
    if hum then hum.WalkSpeed = S.SpeedValue end
end)

-- Dungeon helper
local function runDungeon(flagKey, enterKws)
    task.spawn(function()
        while true do
            task.wait(1.2)
            if not S[flagKey] then continue end

            local pr = findPrompt(enterKws)
            if pr then
                local pp = pr.Parent
                local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
                if pos then safeTP(pos); task.wait(0.35) end
                firePrompt(pr)
                task.wait(2.5)
            end

            for _ = 1, 80 do
                if not S[flagKey] then break end
                local killed = killNearest(flagKey)
                if not killed then
                    local adv = findPrompt({
                        "next", "advance", "continue", "exit", "door",
                        "portal", "enter", "pass", "open", "sala",
                        "porta", "proximo", "floor", "room"
                    })
                    if adv then
                        local ap = adv.Parent
                        local apos = ap and (ap:IsA("BasePart") and ap.Position or (ap.PrimaryPart and ap.PrimaryPart.Position))
                        if apos then safeTP(apos); task.wait(0.25) end
                        firePrompt(adv)
                    end
                end
                task.wait(0.6)
            end
        end
    end)
end

runDungeon("AutoDungeon",   {"dungeon", "entrar", "enter dungeon", "gate"})
runDungeon("AutoInfernal",  {"infernal", "castle", "castelo"})
runDungeon("AutoBloodmoon", {"bloodmoon", "manor", "blood moon"})
runDungeon("AutoEclipse",   {"eclipse", "court"})
runDungeon("AutoArquiteto", {"arquiteto", "architect", "heavenly", "detritos"})
runDungeon("AutoDragon",    {"dragon", "antares", "dragon monarch", "dragon keep", "dragon's domain"})

-- Bloodmoon hide
task.spawn(function()
    while true do
        task.wait(0.6)
        if not S.AutoBloodmoon then continue end
        local boss = findByName({"countess", "vilao", "monster_boss", "boss_main", "pumpkin"})
        if boss then
            local cHum = boss:FindFirstChildOfClass("Humanoid")
            if cHum and cHum.Health > 0 then
                local hide = findPrompt({"hide", "esconder", "coffin", "caixao", "closet", "armario"})
                if hide then
                    local hp = hide.Parent
                    local pos = hp and (hp:IsA("BasePart") and hp.Position or (hp.PrimaryPart and hp.PrimaryPart.Position))
                    if pos then safeTP(pos); task.wait(0.2) end
                    firePrompt(hide)
                    task.wait(8)
                end
            end
        end
    end
end)

-- Auto Raid
task.spawn(function()
    while true do
        task.wait(2)
        if not S.AutoRaid then continue end
        local pr = findPrompt({"raid", "worldboss", "kamish", "nightmare", "monarch", "antares"})
        if pr then
            local pp = pr.Parent
            local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
            if pos then safeTP(pos); task.wait(0.3) end
            firePrompt(pr)
            task.wait(3)
            for _ = 1, 40 do
                if not S.AutoRaid then break end
                killNearest("AutoRaid")
                task.wait(0.5)
            end
        end
    end
end)

-- Character respawn safety
lp.CharacterAdded:Connect(function()
    task.wait(1)
    cacheRemotes()
    if S.Noclip then setNoclip(true) end
end)

-- ═══════════════════════════════════════
-- UI THEME (clean, dark, no vibecode)
-- ═══════════════════════════════════════
local Theme = {
    bg        = Color3.fromRGB(12, 12, 14),
    surface   = Color3.fromRGB(18, 18, 22),
    surface2  = Color3.fromRGB(24, 24, 30),
    border    = Color3.fromRGB(36, 36, 44),
    accent    = Color3.fromRGB(140, 90, 255),
    accentDim = Color3.fromRGB(90, 55, 170),
    text      = Color3.fromRGB(235, 235, 245),
    textMuted = Color3.fromRGB(130, 130, 145),
    success   = Color3.fromRGB(70, 200, 130),
    danger    = Color3.fromRGB(220, 70, 80),
    white     = Color3.fromRGB(255, 255, 255),
}

if gui:FindFirstChild("AriseHub") then
    gui.AriseHub:Destroy()
end

local sg = Instance.new("ScreenGui")
sg.Name = "AriseHub"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.Parent = gui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 720, 0, 460)
main.Position = UDim2.new(0.5, -360, 0.5, -230)
main.BackgroundColor3 = Theme.bg
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = sg
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 8)

local stroke = Instance.new("UIStroke", main)
stroke.Color = Theme.border
stroke.Thickness = 1

-- Top bar
local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 42)
top.BackgroundColor3 = Theme.surface
top.BorderSizePixel = 0
top.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 200, 1, 0)
title.Position = UDim2.new(0, 16, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Arise Hub"
title.TextColor3 = Theme.text
title.TextSize = 15
title.Font = Enum.Font.GothamMedium
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0, 280, 1, 0)
subtitle.Position = UDim2.new(0, 110, 0, 0)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Final Arise  ·  Dragon Monarch"
subtitle.TextColor3 = Theme.textMuted
subtitle.TextSize = 12
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = top

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 32, 0, 32)
closeBtn.Position = UDim2.new(1, -40, 0.5, -16)
closeBtn.BackgroundColor3 = Theme.surface2
closeBtn.Text = "×"
closeBtn.TextColor3 = Theme.textMuted
closeBtn.TextSize = 18
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false
closeBtn.Parent = top
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

closeBtn.MouseButton1Click:Connect(function()
    main.Visible = false
end)

-- Drag
local dragging, dragStart, startPos
top.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = main.Position
    end
end)
UIS.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)
UIS.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = false
    end
end)

-- Sidebar
local side = Instance.new("Frame")
side.Size = UDim2.new(0, 140, 1, -42)
side.Position = UDim2.new(0, 0, 0, 42)
side.BackgroundColor3 = Theme.surface
side.BorderSizePixel = 0
side.Parent = main

local sideLayout = Instance.new("UIListLayout", side)
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Padding = UDim.new(0, 2)
local sidePad = Instance.new("UIPadding", side)
sidePad.PaddingTop = UDim.new(0, 10)
sidePad.PaddingLeft = UDim.new(0, 8)
sidePad.PaddingRight = UDim.new(0, 8)

-- Content
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -140, 1, -42)
content.Position = UDim2.new(0, 140, 0, 42)
content.BackgroundColor3 = Theme.bg
content.BorderSizePixel = 0
content.ClipsDescendants = true
content.Parent = main

local pages = {}
local currentPage = nil

local function createPage(name)
    local sc = Instance.new("ScrollingFrame")
    sc.Size = UDim2.new(1, 0, 1, 0)
    sc.BackgroundTransparency = 1
    sc.BorderSizePixel = 0
    sc.ScrollBarThickness = 3
    sc.ScrollBarImageColor3 = Theme.border
    sc.CanvasSize = UDim2.new(0, 0, 0, 0)
    sc.AutomaticCanvasSize = Enum.AutomaticSize.Y
    sc.Visible = false
    sc.Parent = content

    local pad = Instance.new("UIPadding", sc)
    pad.PaddingTop = UDim.new(0, 14)
    pad.PaddingBottom = UDim.new(0, 14)
    pad.PaddingLeft = UDim.new(0, 16)
    pad.PaddingRight = UDim.new(0, 16)

    local list = Instance.new("UIListLayout", sc)
    list.SortOrder = Enum.SortOrder.LayoutOrder
    list.Padding = UDim.new(0, 6)

    pages[name] = sc
    return sc
end

local function switchPage(name)
    for n, p in pairs(pages) do
        p.Visible = (n == name)
    end
    currentPage = name
end

local function addSideButton(name, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.surface
    btn.Text = name
    btn.TextColor3 = Theme.textMuted
    btn.TextSize = 13
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = side
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.MouseButton1Click:Connect(function()
        for _, child in ipairs(side:GetChildren()) do
            if child:IsA("TextButton") then
                child.BackgroundColor3 = Theme.surface
                child.TextColor3 = Theme.textMuted
            end
        end
        btn.BackgroundColor3 = Theme.surface2
        btn.TextColor3 = Theme.text
        switchPage(name)
    end)
    return btn
end

local function section(parent, text, order)
    local f = Instance.new("Frame")
    f.Size = UDim2.new(1, 0, 0, 22)
    f.BackgroundTransparency = 1
    f.LayoutOrder = order
    f.Parent = parent

    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, 0, 1, 0)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = Theme.textMuted
    l.TextSize = 11
    l.Font = Enum.Font.GothamMedium
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.Parent = f
end

local function toggle(parent, label, key, order)
    local row = Instance.new("Frame")
    row.Size = UDim2.new(1, 0, 0, 36)
    row.BackgroundColor3 = Theme.surface2
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -56, 1, 0)
    lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Theme.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 36, 0, 18)
    track.Position = UDim2.new(1, -46, 0.5, -9)
    track.BackgroundColor3 = Theme.border
    track.BorderSizePixel = 0
    track.Parent = row
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Theme.textMuted
    knob.BorderSizePixel = 0
    knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local on = S[key]
        TweenService:Create(track, TweenInfo.new(0.12), {
            BackgroundColor3 = on and Theme.accent or Theme.border
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.12), {
            Position = on and UDim2.new(0, 20, 0.5, -7) or UDim2.new(0, 2, 0.5, -7),
            BackgroundColor3 = on and Theme.white or Theme.textMuted
        }):Play()
        if key == "Noclip" then setNoclip(on) end
    end

    row.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            S[key] = not S[key]
            refresh()
        end
    end)
    refresh()
end

local function button(parent, label, cb, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 34)
    btn.BackgroundColor3 = Theme.surface2
    btn.Text = label
    btn.TextColor3 = Theme.text
    btn.TextSize = 13
    btn.Font = Enum.Font.Gotham
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.Parent = parent
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

    btn.MouseEnter:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Theme.border}):Play()
    end)
    btn.MouseLeave:Connect(function()
        TweenService:Create(btn, TweenInfo.new(0.1), {BackgroundColor3 = Theme.surface2}):Play()
    end)
    btn.MouseButton1Click:Connect(function()
        pcall(cb)
    end)
end

local function slider(parent, label, minV, maxV, key, order)
    local wrap = Instance.new("Frame")
    wrap.Size = UDim2.new(1, 0, 0, 50)
    wrap.BackgroundColor3 = Theme.surface2
    wrap.BorderSizePixel = 0
    wrap.LayoutOrder = order
    wrap.Parent = parent
    Instance.new("UICorner", wrap).CornerRadius = UDim.new(0, 6)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(0.6, 0, 0, 20)
    lbl.Position = UDim2.new(0, 12, 0, 6)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Theme.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = wrap

    local val = Instance.new("TextLabel")
    val.Size = UDim2.new(0.35, -12, 0, 20)
    val.Position = UDim2.new(0.65, 0, 0, 6)
    val.BackgroundTransparency = 1
    val.Text = tostring(S[key])
    val.TextColor3 = Theme.textMuted
    val.TextSize = 13
    val.Font = Enum.Font.GothamMedium
    val.TextXAlignment = Enum.TextXAlignment.Right
    val.Parent = wrap

    local track = Instance.new("Frame")
    track.Size = UDim2.new(1, -24, 0, 4)
    track.Position = UDim2.new(0, 12, 0, 34)
    track.BackgroundColor3 = Theme.border
    track.BorderSizePixel = 0
    track.Parent = wrap
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((S[key] - minV) / (maxV - minV), 0, 1, 0)
    fill.BackgroundColor3 = Theme.accent
    fill.BorderSizePixel = 0
    fill.Parent = track
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local sliding = false
    local function update(x)
        local rel = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
        local v = math.floor(minV + rel * (maxV - minV))
        S[key] = v
        val.Text = tostring(v)
        fill.Size = UDim2.new(rel, 0, 1, 0)
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            sliding = true
            update(input.Position.X)
        end
    end)
    UIS.InputChanged:Connect(function(input)
        if sliding and input.UserInputType == Enum.UserInputType.MouseMovement then
            update(input.Position.X)
        end
    end)
    UIS.InputEnded:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            sliding = false
        end
    end)
end

-- ═══════════════════════════════════════
-- PAGES
-- ═══════════════════════════════════════
local farmPage = createPage("Farm")
addSideButton("Farm", 1)
section(farmPage, "COMBAT", 1)
toggle(farmPage, "Auto Farm", "AutoFarm", 2)
toggle(farmPage, "Auto Arise", "AutoArise", 3)
toggle(farmPage, "Auto Sell Shadows", "AutoSell", 4)
toggle(farmPage, "Auto Destroy", "AutoDestroy", 5)
section(farmPage, "AUTOMATION", 6)
toggle(farmPage, "Auto Enchant", "AutoEnchant", 7)
toggle(farmPage, "Auto Infuse / Forge", "AutoInfuse", 8)
toggle(farmPage, "Collect AFK Rewards", "AutoCollectAFK", 9)
toggle(farmPage, "Anti-AFK", "AntiAFK", 10)

local dungPage = createPage("Dungeon")
addSideButton("Dungeon", 2)
section(dungPage, "GATES", 1)
toggle(dungPage, "Auto Dungeon", "AutoDungeon", 2)
toggle(dungPage, "Auto Rank Up", "AutoRankUp", 3)
toggle(dungPage, "Infernal Castle", "AutoInfernal", 4)
section(dungPage, "NIGHT OF MONARCHS", 5)
toggle(dungPage, "Bloodmoon Manor", "AutoBloodmoon", 6)
toggle(dungPage, "Eclipse Court", "AutoEclipse", 7)
toggle(dungPage, "Arquiteto / Heavenly", "AutoArquiteto", 8)
section(dungPage, "FINAL ARISE", 9)
toggle(dungPage, "Dragon Monarch / Island 34", "AutoDragon", 10)

local function tpPrompt(kws)
    local p = findPrompt(kws)
    if not p then return end
    local pp = p.Parent
    local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
    if pos then safeTP(pos); task.wait(0.3) end
    firePrompt(p)
end

section(dungPage, "QUICK ENTER", 11)
button(dungPage, "Enter Dungeon", function() tpPrompt({"dungeon", "entrar", "gate"}) end, 12)
button(dungPage, "Infernal Castle", function() tpPrompt({"infernal", "castle"}) end, 13)
button(dungPage, "Bloodmoon Manor", function() tpPrompt({"bloodmoon", "manor"}) end, 14)
button(dungPage, "Eclipse Court", function() tpPrompt({"eclipse", "court"}) end, 15)
button(dungPage, "Heavenly / Arquiteto", function() tpPrompt({"arquiteto", "heavenly", "architect"}) end, 16)
button(dungPage, "Dragon Keep / Antares", function() tpPrompt({"dragon", "antares", "dragon keep"}) end, 17)

local raidPage = createPage("Raid")
addSideButton("Raid", 3)
section(raidPage, "RAIDS", 1)
toggle(raidPage, "Auto Raid", "AutoRaid", 2)
section(raidPage, "EVENTS", 3)
button(raidPage, "Nightmare Kamish", function() tpPrompt({"kamish", "nightmare"}) end, 4)
button(raidPage, "Pumpkin King", function() tpPrompt({"pumpkin", "king"}) end, 5)
button(raidPage, "Trick or Treat Gate", function() tpPrompt({"trick", "treat", "halloween"}) end, 6)
button(raidPage, "Dragon Monarch Raid", function() tpPrompt({"dragon monarch", "antares", "final"}) end, 7)

local tpPage = createPage("Teleport")
addSideButton("Teleport", 4)
section(tpPage, "UTILITY", 1)
button(tpPage, "Nearest Mob", function()
    local m = getNearestMob()
    if m then
        local h = m:FindFirstChild("HumanoidRootPart")
        if h then safeTP(h.Position) end
    end
end, 2)
button(tpPage, "Rank Up NPC", function() tpPrompt({"rank", "rankup"}) end, 3)
button(tpPage, "Shadow Upgrader", function() tpPrompt({"shadow", "upgrade"}) end, 4)
button(tpPage, "Arquiteto Boss", function()
    local p = findByName({"arquiteto", "architect"})
    if p then safeTP(p:IsA("BasePart") and p.Position or p:GetPivot().Position) end
end, 5)
section(tpPage, "ISLANDS", 6)

local islands = {
    {"Solo City", {"solocity", "solo"}},
    {"Leveling City", {"levelingcity", "leveling"}},
    {"Grass Village", {"grassvillage", "grass"}},
    {"Brum Island", {"brum"}},
    {"Mori Town", {"mori"}},
    {"Ghoul Island", {"ghoul"}},
    {"XZ City", {"xzcity", "xz"}},
    {"Island 30", {"island30", "ilha30"}},
    {"Blood Moonwoods", {"moonwoods", "bloodmoonwoods"}},
    {"Eclipse Paradise", {"paradise"}},
    {"Abismo de Detritos", {"detritos", "debris"}},
    {"Dragon's Domain (34)", {"dragon", "domain", "island34"}},
}
for i, isl in ipairs(islands) do
    button(tpPage, isl[1], function()
        local p = findByName(isl[2])
        if p then
            safeTP(p:IsA("BasePart") and p.Position or p:GetPivot().Position)
        end
    end, 6 + i)
end

local miscPage = createPage("Misc")
addSideButton("Misc", 5)
section(miscPage, "MOVEMENT", 1)
toggle(miscPage, "Noclip", "Noclip", 2)
toggle(miscPage, "Speed Hack", "SpeedHack", 3)
slider(miscPage, "Speed", 16, 250, "SpeedValue", 4)
section(miscPage, "TOOLS", 5)
button(miscPage, "Rejoin Server", function()
    TS:Teleport(game.PlaceId, lp)
end, 6)
button(miscPage, "Print Remotes", function()
    for _, v in ipairs(RS:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            print("[Remote]", v:GetFullName())
        end
    end
end, 7)
button(miscPage, "Print Prompts", function()
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            print("[Prompt]", v.Parent and v.Parent.Name, "|", v.ActionText)
        end
    end
end, 8)
button(miscPage, "Refresh Remote Cache", function()
    cacheRemotes()
    print("[Arise] Remotes refreshed")
end, 9)

local cfgPage = createPage("Config")
addSideButton("Config", 6)
section(cfgPage, "KEYBIND", 1)

local keyBtn = Instance.new("TextButton")
keyBtn.Size = UDim2.new(1, 0, 0, 34)
keyBtn.BackgroundColor3 = Theme.surface2
keyBtn.Text = "Toggle Key: RightShift"
keyBtn.TextColor3 = Theme.text
keyBtn.TextSize = 13
keyBtn.Font = Enum.Font.Gotham
keyBtn.BorderSizePixel = 0
keyBtn.AutoButtonColor = false
keyBtn.LayoutOrder = 2
keyBtn.Parent = cfgPage
Instance.new("UICorner", keyBtn).CornerRadius = UDim.new(0, 6)

local listening = false
keyBtn.MouseButton1Click:Connect(function()
    listening = true
    keyBtn.Text = "Press any key..."
end)

section(cfgPage, "AUTO EXECUTE", 3)
local aeStatus = Instance.new("TextLabel")
aeStatus.Size = UDim2.new(1, 0, 0, 22)
aeStatus.BackgroundTransparency = 1
aeStatus.TextSize = 12
aeStatus.Font = Enum.Font.Gotham
aeStatus.TextXAlignment = Enum.TextXAlignment.Left
aeStatus.LayoutOrder = 4
aeStatus.Parent = cfgPage

local AE_PATH = "autoexec/AriseCrossover.lua"
local function checkAE()
    local ok, res = pcall(function() return isfile(AE_PATH) end)
    if ok and res then
        aeStatus.Text = "Status: Active"
        aeStatus.TextColor3 = Theme.success
    else
        aeStatus.Text = "Status: Inactive"
        aeStatus.TextColor3 = Theme.danger
    end
end
checkAE()

button(cfgPage, "Enable Auto Execute", function()
    pcall(function()
        if not isfolder("autoexec") then makefolder("autoexec") end
        writefile(AE_PATH, 'loadstring(game:HttpGet("https://raw.githubusercontent.com/Mopera-tech/AriseCrossover.lua/refs/heads/main/AriseCrossover.lua"))()')
    end)
    checkAE()
end, 5)

button(cfgPage, "Disable Auto Execute", function()
    pcall(function()
        if isfile(AE_PATH) then delfile(AE_PATH) end
    end)
    checkAE()
end, 6)

-- Keybind handler
UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if listening and input.UserInputType == Enum.UserInputType.Keyboard then
        S.OpenKey = input.KeyCode
        keyBtn.Text = "Toggle Key: " .. input.KeyCode.Name
        listening = false
        return
    end
    if input.KeyCode == S.OpenKey then
        main.Visible = not main.Visible
    end
end)

-- Start on Farm
for _, child in ipairs(side:GetChildren()) do
    if child:IsA("TextButton") and child.Text == "Farm" then
        child.BackgroundColor3 = Theme.surface2
        child.TextColor3 = Theme.text
        break
    end
end
switchPage("Farm")

print("[Arise Hub] loaded · " .. S.OpenKey.Name .. " to toggle")
