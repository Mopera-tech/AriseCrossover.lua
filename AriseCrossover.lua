--[[
    Arise Crossover Hub
    Real Executor | Final Arise / Dragon Monarch Update
    Nov 2026 rewrite v2 — Tween movement + working combat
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
    TweenSpeed      = 0.18, -- seconds for movement tween
}

local RANKS = {
    "E","D","C","B","A","S","SS","G","GM",
    "N","N+","HSR","HSR+","UGM","MR","MR+",
    "GR","GR+","GL","GL+","SM"
}

-- ═══════════════════════════════════════
-- CACHE / UTILS
-- ═══════════════════════════════════════
local CachedRemotes = {}
local function cacheRemotes()
    CachedRemotes = {}
    for _, v in ipairs(RS:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            CachedRemotes[v.Name:lower()] = v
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

-- Smooth movement (tween + velocity zero + anchor lock)
local currentTween
local function tweenTo(pos)
    local hrp = getHRP()
    if not hrp or not pos then return end

    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end

    -- stop physics interference
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)

    local target = CFrame.new(pos + Vector3.new(0, 2.8, 0))
    local dist = (hrp.Position - target.Position).Magnitude
    if dist < 4 then
        hrp.CFrame = target
        return
    end

    -- distance-based duration (fast but stable)
    local dur = math.clamp(dist / 90, 0.12, 0.55)
    if S.TweenSpeed and S.TweenSpeed > 0 then
        dur = math.clamp(S.TweenSpeed + (dist / 180), 0.1, 0.7)
    end

    local wasAnchored = hrp.Anchored
    hrp.Anchored = true

    local info = TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
    currentTween = TweenService:Create(hrp, info, {CFrame = target})
    currentTween:Play()
    local ok = pcall(function() currentTween.Completed:Wait() end)
    currentTween = nil
    hrp.Anchored = wasAnchored

    -- snap if still far (anti-stuck)
    if (hrp.Position - target.Position).Magnitude > 6 then
        hrp.CFrame = target
    end
end

local function hardTP(pos)
    local hrp = getHRP()
    if not hrp or not pos then return end
    if currentTween then
        pcall(function() currentTween:Cancel() end)
        currentTween = nil
    end
    pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
    end)
    hrp.CFrame = CFrame.new(pos + Vector3.new(0, 2.8, 0))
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
    local roots = {
        workspace:FindFirstChild("Mobs"),
        workspace:FindFirstChild("Enemies"),
        workspace:FindFirstChild("Monsters"),
        workspace:FindFirstChild("NPCs"),
        workspace:FindFirstChild("Living"),
        workspace,
    }
    for _, root in ipairs(roots) do
        if root then
            for _, v in ipairs(root:GetDescendants()) do
                if v:IsA("Model") and v ~= char and not isPlayerChar(v) then
                    local mhrp = v:FindFirstChild("HumanoidRootPart") or v:FindFirstChild("Torso") or v:FindFirstChild("UpperTorso")
                    local mhum = v:FindFirstChildOfClass("Humanoid")
                    if mhrp and mhum and mhum.Health > 0 then
                        table.insert(mobs, {model = v, hrp = mhrp, hum = mhum})
                    end
                end
            end
            if #mobs > 0 then break end
        end
    end
    return mobs
end

local function getNearestMob()
    local hrp = getHRP()
    if not hrp then return nil end
    local best, bd = nil, math.huge
    for _, entry in ipairs(getAllMobs()) do
        local d = (hrp.Position - entry.hrp.Position).Magnitude
        if d < bd then
            best, bd = entry, d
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

-- Combat helpers
local function doAttack()
    -- try remotes first
    local atk = getRemote({"attack", "hit", "swing", "combat", "damage", "m1", "click"})
    if atk then
        pcall(function() atk:FireServer() end)
        return
    end
    -- fallback mouse
    pcall(function()
        VIM:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(0.04)
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end)
end

local function killNearest(flagKey)
    local entry = getNearestMob()
    if not entry then return false end

    local mhrp, mhum = entry.hrp, entry.hum
    if not mhrp or not mhum or mhum.Health <= 0 then return false end

    -- tween close
    tweenTo(mhrp.Position)

    local t1 = tick()
    while mhum.Health > 0 and tick() - t1 < 20 do
        if flagKey and not S[flagKey] then break end
        local hrp = getHRP()
        if not hrp then break end
        local dist = (hrp.Position - mhrp.Position).Magnitude
        if dist > 12 then
            tweenTo(mhrp.Position)
        end
        doAttack()
        task.wait(0.08)
    end

    if S.AutoArise and mhum.Health <= 0 then
        local ar = getRemote({"arise", "awaken", "shadow", "summon"})
        if ar then
            pcall(function() ar:FireServer(entry.model) end)
        end
        task.wait(0.3)
    end
    return true
end

-- ═══════════════════════════════════════
-- LOOPS
-- ═══════════════════════════════════════
task.spawn(function()
    while true do
        task.wait(0.12)
        if not S.AutoFarm then continue end
        local ok = killNearest("AutoFarm")
        if not ok then task.wait(0.4) end
    end
end)

task.spawn(function()
    while true do
        task.wait(3.5)
        if S.AutoSell then
            local r = getRemote({"sell", "vender", "sellshadow", "sellall"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoDestroy then
            local r = getRemote({"destroy", "sacrifice", "break", "delete"})
            if r then pcall(function() r:FireServer() end) end
        end
        if S.AutoCollectAFK then
            local r = getRemote({"claim", "collect", "afk", "reward", "daily"})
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
        task.wait(45)
        if not S.AntiAFK then continue end
        pcall(function()
            VIM:SendKeyEvent(true, Enum.KeyCode.Space, false, game)
            task.wait(0.06)
            VIM:SendKeyEvent(false, Enum.KeyCode.Space, false, game)
        end)
    end
end)

local function getPromptPos(pr)
    if not pr then return nil end
    local pp = pr.Parent
    if not pp then return nil end
    if pp:IsA("BasePart") then return pp.Position end
    if pp.PrimaryPart then return pp.PrimaryPart.Position end
    local part = pp:FindFirstChildWhichIsA("BasePart")
    return part and part.Position
end

-- Rank Up (prompt + remote + UI button fallback)
task.spawn(function()
    while true do
        task.wait(1.8)
        if not S.AutoRankUp then continue end

        -- 1) ProximityPrompt
        local pr = findPrompt({
            "rank", "rankup", "rank up", "upgrade rank", "promote",
            "ascension", "rank-up", "increase rank", "next rank"
        })
        if pr then
            local pos = getPromptPos(pr)
            if pos then
                tweenTo(pos)
                task.wait(0.2)
            end
            firePrompt(pr)
            task.wait(1.2)
            continue
        end

        -- 2) Remote
        local r = getRemote({
            "rankup", "rank_up", "upgraderank", "promoterank",
            "ascension", "rank", "promoter"
        })
        if r then
            pcall(function()
                if r:IsA("RemoteFunction") then
                    r:InvokeServer()
                else
                    r:FireServer()
                    r:FireServer(S.TargetRank)
                    r:FireServer("RankUp")
                end
            end)
            task.wait(1.0)
            continue
        end

        -- 3) UI button inside PlayerGui
        for _, v in ipairs(gui:GetDescendants()) do
            if (v:IsA("TextButton") or v:IsA("ImageButton")) then
                local t = ((v.Text or "") .. " " .. v.Name):lower()
                if t:find("rank") and (t:find("up") or t:find("upgrade") or t:find("promote") or t:find("ascend")) then
                    pcall(function()
                        firesignal(v.MouseButton1Click)
                    end)
                    task.wait(0.8)
                    break
                end
            end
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
            if p:IsA("BasePart") then p.CanCollide = false end
        end
    end)
end

RunService.Heartbeat:Connect(function()
    if not S.SpeedHack then return end
    local hum = getHum()
    if hum then hum.WalkSpeed = S.SpeedValue end
end)

-- ═══════════════════════════════════════
-- DUNGEON RUNNER (fixed advance logic)
-- ═══════════════════════════════════════
local function findAdvancePrompt(ignorePos, minDist)
    minDist = minDist or 25
    local keywords = {
        "next", "advance", "continue", "exit", "door",
        "portal", "enter", "pass", "open", "sala",
        "porta", "proximo", "floor", "room", "leave",
        "next room", "next floor", "avançar", "seguir"
    }
    local best, bestDist = nil, math.huge
    local hrp = getHRP()
    local myPos = hrp and hrp.Position

    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            local a = (v.ActionText or ""):lower()
            local n = (v.Parent and v.Parent.Name or ""):lower()
            local match = false
            for _, kw in ipairs(keywords) do
                if a:find(kw, 1, true) or n:find(kw, 1, true) then
                    match = true
                    break
                end
            end
            if match then
                local pos = getPromptPos(v)
                if pos then
                    -- ignore the entry portal we just used
                    if ignorePos and (pos - ignorePos).Magnitude < minDist then
                        continue
                    end
                    local d = myPos and (pos - myPos).Magnitude or 0
                    -- prefer closest valid advance prompt that is NOT the entry
                    if d < bestDist then
                        best, bestDist = v, d
                    end
                end
            end
        end
    end
    return best
end

local function goToAndFire(pr, useHard)
    if not pr then return false end
    local pos = getPromptPos(pr)
    if pos then
        if useHard then hardTP(pos) else tweenTo(pos) end
        task.wait(0.25)
    end
    firePrompt(pr)
    -- fire twice for laggy prompts
    task.wait(0.15)
    firePrompt(pr)
    return true
end

local function runDungeon(flagKey, enterKws)
    task.spawn(function()
        local lastEntryPos = nil
        local inside = false
        local stuckTimer = 0
        local enterAttempts = 0

        while true do
            task.wait(0.55)
            if not S[flagKey] then
                inside = false
                lastEntryPos = nil
                stuckTimer = 0
                enterAttempts = 0
                continue
            end

            -- Outside: try to enter
            if not inside then
                local pr = findPrompt(enterKws)
                if pr then
                    local pos = getPromptPos(pr)
                    if pos then
                        lastEntryPos = pos
                        -- first tries tween, after fails use hardTP
                        local useHard = enterAttempts >= 2
                        goToAndFire(pr, useHard)
                        enterAttempts = enterAttempts + 1
                        task.wait(2.2)
                        -- assume entered (game loads dungeon)
                        inside = true
                        stuckTimer = 0
                    end
                else
                    enterAttempts = 0
                end
                continue
            end

            -- Inside: clear room then advance
            local killed = killNearest(flagKey)

            if not killed then
                local adv = findAdvancePrompt(lastEntryPos, 25)
                if adv then
                    local apos = getPromptPos(adv)
                    if apos then
                        lastEntryPos = apos
                        goToAndFire(adv, stuckTimer > 4)
                        task.wait(1.8)
                        stuckTimer = 0
                    end
                else
                    stuckTimer = stuckTimer + 1
                    if stuckTimer > 8 then
                        local any = findPrompt({
                            "next", "door", "portal", "exit", "continue",
                            "sala", "porta", "floor", "room", "advance",
                            "leave", "proximo", "avançar"
                        })
                        if any then
                            local p = getPromptPos(any)
                            if p then lastEntryPos = p end
                            goToAndFire(any, true)
                            task.wait(1.8)
                        end
                        stuckTimer = 0
                    end
                end
            else
                stuckTimer = 0
            end
        end
    end)
end

runDungeon("AutoDungeon",   {"dungeon", "entrar", "enter dungeon", "gate", "red gate"})
runDungeon("AutoInfernal",  {"infernal", "castle", "castelo"})
runDungeon("AutoBloodmoon", {"bloodmoon", "manor", "blood moon"})
runDungeon("AutoEclipse",   {"eclipse", "court"})
runDungeon("AutoArquiteto", {"arquiteto", "architect", "heavenly", "detritos"})
runDungeon("AutoDragon",    {"dragon", "antares", "dragon monarch", "dragon keep", "dragon's domain"})

-- ═══════════════════════════════════════
-- BLOODMOON MANOR — Countess hide + Seals
-- ═══════════════════════════════════════
local function isCountessHunting()
    -- Check model names
    for _, m in ipairs(workspace:GetDescendants()) do
        if m:IsA("Model") and not isPlayerChar(m) then
            local n = m.Name:lower()
            if n:find("countess") or n:find("wesil") or n:find("wessle") or n:find("wesle") then
                local hum = m:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    return true, m
                end
            end
        end
    end
    -- Also check common billboard / status text
    for _, v in ipairs(gui:GetDescendants()) do
        if v:IsA("TextLabel") or v:IsA("TextButton") then
            local t = (v.Text or ""):lower()
            if t:find("countess") and (t:find("hunt") or t:find("hide") or t:find("coming") or t:find("nearby")) then
                return true, nil
            end
        end
    end
    return false, nil
end

local function findHideSpot()
    local kws = {"hide", "esconder", "coffin", "caixao", "closet", "armario", "cabinet", "wardrobe", "hide here"}
    local best, bestDist = nil, math.huge
    local hrp = getHRP()
    local myPos = hrp and hrp.Position
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            local a = (v.ActionText or ""):lower()
            local n = (v.Parent and v.Parent.Name or ""):lower()
            local match = false
            for _, kw in ipairs(kws) do
                if a:find(kw, 1, true) or n:find(kw, 1, true) then
                    match = true
                    break
                end
            end
            if match then
                local pos = getPromptPos(v)
                if pos and myPos then
                    local d = (pos - myPos).Magnitude
                    if d < bestDist then
                        best, bestDist = v, d
                    end
                elseif pos then
                    return v
                end
            end
        end
    end
    return best
end

local function breakBloodSeal()
    -- Priority: kill Butlers near seals, then interact with seal
    local sealKws = {"blood seal", "seal", "selo", "bloodseal", "destroy seal", "break seal"}
    local butlerKws = {"butler", "mordomo", "servant"}

    -- First kill any nearby butler
    for _, m in ipairs(getAllMobs()) do
        local n = m.Name:lower()
        for _, kw in ipairs(butlerKws) do
            if n:find(kw, 1, true) then
                local hum = m:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    local root = m:FindFirstChild("HumanoidRootPart") or m.PrimaryPart
                    if root then
                        tweenTo(root.Position)
                        -- spam attack until dead or timeout
                        local t0 = tick()
                        while hum.Health > 0 and tick() - t0 < 12 and S.AutoBloodmoon do
                            pcall(function()
                                local atk = getRemote({"attack", "damage", "hit", "combat"})
                                if atk then atk:FireServer(m) end
                            end)
                            task.wait(0.25)
                        end
                    end
                end
            end
        end
    end

    -- Then try seal prompt
    local seal = findPrompt(sealKws)
    if seal then
        local pos = getPromptPos(seal)
        if pos then
            tweenTo(pos)
            task.wait(0.25)
            firePrompt(seal)
            task.wait(1.2)
            return true
        end
    end
    return false
end

-- Main Bloodmoon logic loop (hide priority over everything)
task.spawn(function()
    while true do
        task.wait(0.35)
        if not S.AutoBloodmoon then continue end

        local hunting, countess = isCountessHunting()
        if hunting then
            local hide = findHideSpot()
            if hide then
                local pos = getPromptPos(hide)
                if pos then
                    -- cancel current tween and hard move if needed
                    if currentTween then pcall(function() currentTween:Cancel() end) end
                    hardTP(pos)
                    task.wait(0.15)
                    firePrompt(hide)
                    -- stay hidden for a bit
                    task.wait(6.5)
                end
            end
            continue -- while hunting, do not farm or advance
        end

        -- Not hunting → try seals first (doors 13/26/36)
        breakBloodSeal()
    end
end)

-- Auto Raid
task.spawn(function()
    while true do
        task.wait(1.8)
        if not S.AutoRaid then continue end
        local pr = findPrompt({"raid", "worldboss", "kamish", "nightmare", "monarch", "antares", "dragon monarch"})
        if pr then
            local pp = pr.Parent
            local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
            if pos then tweenTo(pos); task.wait(0.25) end
            firePrompt(pr)
            task.wait(2.5)
            for _ = 1, 50 do
                if not S.AutoRaid then break end
                killNearest("AutoRaid")
                task.wait(0.4)
            end
        end
    end
end)

lp.CharacterAdded:Connect(function()
    task.wait(1.2)
    cacheRemotes()
    if S.Noclip then setNoclip(true) end
end)

-- ═══════════════════════════════════════
-- UI
-- ═══════════════════════════════════════
local Theme = {
    bg        = Color3.fromRGB(10, 10, 13),
    surface   = Color3.fromRGB(16, 16, 20),
    surface2  = Color3.fromRGB(22, 22, 28),
    surface3  = Color3.fromRGB(28, 28, 36),
    border    = Color3.fromRGB(42, 42, 54),
    accent    = Color3.fromRGB(148, 96, 255),
    accent2   = Color3.fromRGB(100, 70, 220),
    glow      = Color3.fromRGB(180, 140, 255),
    text      = Color3.fromRGB(242, 242, 250),
    textMuted = Color3.fromRGB(120, 120, 140),
    success   = Color3.fromRGB(70, 210, 140),
    danger    = Color3.fromRGB(230, 70, 90),
    white     = Color3.fromRGB(255, 255, 255),
}

if gui:FindFirstChild("AriseHub") then
    gui.AriseHub:Destroy()
end

local sg = Instance.new("ScreenGui")
sg.Name = "AriseHub"
sg.ResetOnSpawn = false
sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
sg.IgnoreGuiInset = true
sg.Parent = gui

local main = Instance.new("Frame")
main.Name = "Main"
main.Size = UDim2.new(0, 740, 0, 480)
main.Position = UDim2.new(0.5, -370, 0.5, -240)
main.BackgroundColor3 = Theme.bg
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Parent = sg
Instance.new("UICorner", main).CornerRadius = UDim.new(0, 12)
local stroke = Instance.new("UIStroke", main)
stroke.Color = Theme.border
stroke.Thickness = 1.2
stroke.Transparency = 0.15

-- soft shadow under panel
local shadow = Instance.new("ImageLabel")
shadow.Name = "Shadow"
shadow.BackgroundTransparency = 1
shadow.Image = "rbxassetid://5028857084"
shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
shadow.ImageTransparency = 0.45
shadow.ScaleType = Enum.ScaleType.Slice
shadow.SliceCenter = Rect.new(24, 24, 276, 276)
shadow.Size = UDim2.new(1, 40, 1, 40)
shadow.Position = UDim2.new(0, -20, 0, -16)
shadow.ZIndex = 0
shadow.Parent = main

-- Top bar
local top = Instance.new("Frame")
top.Size = UDim2.new(1, 0, 0, 48)
top.BackgroundColor3 = Theme.surface
top.BorderSizePixel = 0
top.Parent = main

-- accent line under top
local accentLine = Instance.new("Frame")
accentLine.Size = UDim2.new(1, 0, 0, 2)
accentLine.Position = UDim2.new(0, 0, 1, -2)
accentLine.BackgroundColor3 = Theme.accent
accentLine.BorderSizePixel = 0
accentLine.Parent = top
local accentGrad = Instance.new("UIGradient", accentLine)
accentGrad.Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, Theme.accent2),
    ColorSequenceKeypoint.new(0.5, Theme.glow),
    ColorSequenceKeypoint.new(1, Theme.accent2),
})

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 200, 1, 0)
title.Position = UDim2.new(0, 18, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Arise Hub"
title.TextColor3 = Theme.text
title.TextSize = 16
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = top

local subtitle = Instance.new("TextLabel")
subtitle.Size = UDim2.new(0, 300, 1, 0)
subtitle.Position = UDim2.new(0, 120, 0, 0)
subtitle.BackgroundTransparency = 1
subtitle.Text = "Final Arise  ·  Dragon Monarch"
subtitle.TextColor3 = Theme.textMuted
subtitle.TextSize = 12
subtitle.Font = Enum.Font.Gotham
subtitle.TextXAlignment = Enum.TextXAlignment.Left
subtitle.Parent = top

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 34, 0, 34)
closeBtn.Position = UDim2.new(1, -42, 0.5, -17)
closeBtn.BackgroundColor3 = Theme.surface2
closeBtn.Text = "×"
closeBtn.TextColor3 = Theme.textMuted
closeBtn.TextSize = 20
closeBtn.Font = Enum.Font.GothamBold
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false
closeBtn.Parent = top
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)
closeBtn.MouseEnter:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.12), {
        BackgroundColor3 = Theme.danger, TextColor3 = Theme.white
    }):Play()
end)
closeBtn.MouseLeave:Connect(function()
    TweenService:Create(closeBtn, TweenInfo.new(0.12), {
        BackgroundColor3 = Theme.surface2, TextColor3 = Theme.textMuted
    }):Play()
end)

local function setHubVisible(vis)
    if vis then
        main.Visible = true
        main.Size = UDim2.new(0, 740, 0, 0)
        main.BackgroundTransparency = 0.4
        TweenService:Create(main, TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Size = UDim2.new(0, 740, 0, 480),
            BackgroundTransparency = 0
        }):Play()
    else
        local tw = TweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
            Size = UDim2.new(0, 740, 0, 0),
            BackgroundTransparency = 0.5
        })
        tw:Play()
        tw.Completed:Wait()
        main.Visible = false
        main.Size = UDim2.new(0, 740, 0, 480)
        main.BackgroundTransparency = 0
    end
end

closeBtn.MouseButton1Click:Connect(function()
    setHubVisible(false)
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
side.Size = UDim2.new(0, 148, 1, -48)
side.Position = UDim2.new(0, 0, 0, 48)
side.BackgroundColor3 = Theme.surface
side.BorderSizePixel = 0
side.Parent = main

local sideLayout = Instance.new("UIListLayout", side)
sideLayout.SortOrder = Enum.SortOrder.LayoutOrder
sideLayout.Padding = UDim.new(0, 4)
local sidePad = Instance.new("UIPadding", side)
sidePad.PaddingTop = UDim.new(0, 12)
sidePad.PaddingLeft = UDim.new(0, 10)
sidePad.PaddingRight = UDim.new(0, 10)

-- Content area
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -148, 1, -48)
content.Position = UDim2.new(0, 148, 0, 48)
content.BackgroundColor3 = Theme.bg
content.BorderSizePixel = 0
content.ClipsDescendants = true
content.Parent = main

local pages = {}
local pageButtons = {}
local currentPageName = nil
local animating = false

local function createPage(name)
    local sc = Instance.new("ScrollingFrame")
    sc.Size = UDim2.new(1, 0, 1, 0)
    sc.Position = UDim2.new(0, 0, 0, 0)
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
    if currentPageName == name or animating then return end
    animating = true

    local old = currentPageName and pages[currentPageName]
    local new = pages[name]
    if not new then animating = false; return end

    for n, btn in pairs(pageButtons) do
        local active = (n == name)
        TweenService:Create(btn, TweenInfo.new(0.15), {
            BackgroundColor3 = active and Theme.surface3 or Theme.surface,
            TextColor3 = active and Theme.text or Theme.textMuted
        }):Play()
        local ind = btn:FindFirstChild("ActiveBar")
        if ind then
            TweenService:Create(ind, TweenInfo.new(0.15), {
                BackgroundTransparency = active and 0 or 1
            }):Play()
        end
    end

    if old and old.Visible then
        local out = TweenService:Create(old, TweenInfo.new(0.14, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
            Position = UDim2.new(-0.06, 0, 0, 0)
        })
        out:Play()
        out.Completed:Wait()
        old.Visible = false
        old.Position = UDim2.new(0, 0, 0, 0)
    end

    new.Position = UDim2.new(0.06, 0, 0, 0)
    new.Visible = true
    local inn = TweenService:Create(new, TweenInfo.new(0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
        Position = UDim2.new(0, 0, 0, 0)
    })
    inn:Play()
    inn.Completed:Wait()

    currentPageName = name
    animating = false
end

local function addSideButton(name, order)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, 0, 0, 36)
    btn.BackgroundColor3 = Theme.surface
    btn.Text = "  " .. name
    btn.TextColor3 = Theme.textMuted
    btn.TextSize = 13
    btn.Font = Enum.Font.GothamMedium
    btn.BorderSizePixel = 0
    btn.AutoButtonColor = false
    btn.LayoutOrder = order
    btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.Parent = side
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)

    local bar = Instance.new("Frame")
    bar.Name = "ActiveBar"
    bar.Size = UDim2.new(0, 3, 0.55, 0)
    bar.Position = UDim2.new(0, 0, 0.225, 0)
    bar.BackgroundColor3 = Theme.accent
    bar.BackgroundTransparency = 1
    bar.BorderSizePixel = 0
    bar.Parent = btn
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    btn.MouseEnter:Connect(function()
        if currentPageName ~= name then
            TweenService:Create(btn, TweenInfo.new(0.12), {
                BackgroundColor3 = Theme.surface2
            }):Play()
        end
    end)
    btn.MouseLeave:Connect(function()
        if currentPageName ~= name then
            TweenService:Create(btn, TweenInfo.new(0.12), {
                BackgroundColor3 = Theme.surface
            }):Play()
        end
    end)

    pageButtons[name] = btn
    btn.MouseButton1Click:Connect(function()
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
    row.Size = UDim2.new(1, 0, 0, 38)
    row.BackgroundColor3 = Theme.surface2
    row.BorderSizePixel = 0
    row.LayoutOrder = order
    row.Parent = parent
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0)
    lbl.Position = UDim2.new(0, 14, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text = label
    lbl.TextColor3 = Theme.text
    lbl.TextSize = 13
    lbl.Font = Enum.Font.Gotham
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Parent = row

    local track = Instance.new("Frame")
    track.Size = UDim2.new(0, 40, 0, 20)
    track.Position = UDim2.new(1, -52, 0.5, -10)
    track.BackgroundColor3 = Theme.border
    track.BorderSizePixel = 0
    track.Parent = row
    Instance.new("UICorner", track).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 16, 0, 16)
    knob.Position = UDim2.new(0, 2, 0.5, -8)
    knob.BackgroundColor3 = Theme.textMuted
    knob.BorderSizePixel = 0
    knob.Parent = track
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local function refresh()
        local on = S[key]
        TweenService:Create(track, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
            BackgroundColor3 = on and Theme.accent or Theme.border
        }):Play()
        TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad), {
            Position = on and UDim2.new(0, 22, 0.5, -8) or UDim2.new(0, 2, 0.5, -8),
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
    row.MouseEnter:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), {BackgroundColor3 = Theme.surface3}):Play()
    end)
    row.MouseLeave:Connect(function()
        TweenService:Create(row, TweenInfo.new(0.12), {BackgroundColor3 = Theme.surface2}):Play()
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
-- PAGES CONTENT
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

local function goPrompt(kws)
    local p = findPrompt(kws)
    if not p then return end
    local pp = p.Parent
    local pos = pp and (pp:IsA("BasePart") and pp.Position or (pp.PrimaryPart and pp.PrimaryPart.Position))
    if pos then tweenTo(pos); task.wait(0.25) end
    firePrompt(p)
end

section(dungPage, "QUICK ENTER", 11)
button(dungPage, "Enter Dungeon", function() goPrompt({"dungeon", "entrar", "gate"}) end, 12)
button(dungPage, "Infernal Castle", function() goPrompt({"infernal", "castle"}) end, 13)
button(dungPage, "Bloodmoon Manor", function() goPrompt({"bloodmoon", "manor"}) end, 14)
button(dungPage, "Eclipse Court", function() goPrompt({"eclipse", "court"}) end, 15)
button(dungPage, "Heavenly / Arquiteto", function() goPrompt({"arquiteto", "heavenly", "architect"}) end, 16)
button(dungPage, "Dragon Keep / Antares", function() goPrompt({"dragon", "antares", "dragon keep"}) end, 17)

local raidPage = createPage("Raid")
addSideButton("Raid", 3)
section(raidPage, "RAIDS", 1)
toggle(raidPage, "Auto Raid", "AutoRaid", 2)
section(raidPage, "EVENTS", 3)
button(raidPage, "Nightmare Kamish", function() goPrompt({"kamish", "nightmare"}) end, 4)
button(raidPage, "Pumpkin King", function() goPrompt({"pumpkin", "king"}) end, 5)
button(raidPage, "Trick or Treat Gate", function() goPrompt({"trick", "treat", "halloween"}) end, 6)
button(raidPage, "Dragon Monarch Raid", function() goPrompt({"dragon monarch", "antares", "final"}) end, 7)

local tpPage = createPage("Teleport")
addSideButton("Teleport", 4)
section(tpPage, "UTILITY", 1)
button(tpPage, "Nearest Mob", function()
    local e = getNearestMob()
    if e then tweenTo(e.hrp.Position) end
end, 2)
button(tpPage, "Rank Up NPC", function() goPrompt({"rank", "rankup"}) end, 3)
button(tpPage, "Shadow Upgrader", function() goPrompt({"shadow", "upgrade"}) end, 4)
button(tpPage, "Arquiteto Boss", function()
    local p = findByName({"arquiteto", "architect"})
    if p then tweenTo(p:IsA("BasePart") and p.Position or p:GetPivot().Position) end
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
            tweenTo(p:IsA("BasePart") and p.Position or p:GetPivot().Position)
        end
    end, 6 + i)
end

local miscPage = createPage("Misc")
addSideButton("Misc", 5)
section(miscPage, "MOVEMENT", 1)
toggle(miscPage, "Noclip", "Noclip", 2)
toggle(miscPage, "Speed Hack", "SpeedHack", 3)
slider(miscPage, "Walk Speed", 16, 250, "SpeedValue", 4)
slider(miscPage, "Tween Speed (s)", 0.05, 0.5, "TweenSpeed", 5)
section(miscPage, "TOOLS", 6)
button(miscPage, "Rejoin Server", function()
    TS:Teleport(game.PlaceId, lp)
end, 7)
button(miscPage, "Print Remotes", function()
    for _, v in ipairs(RS:GetDescendants()) do
        if v:IsA("RemoteEvent") or v:IsA("RemoteFunction") then
            print("[Remote]", v:GetFullName())
        end
    end
end, 8)
button(miscPage, "Print Prompts", function()
    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ProximityPrompt") then
            print("[Prompt]", v.Parent and v.Parent.Name, "|", v.ActionText)
        end
    end
end, 9)
button(miscPage, "Refresh Remote Cache", function()
    cacheRemotes()
    print("[Arise] Remotes refreshed")
end, 10)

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

-- Keybind
UIS.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if listening and input.UserInputType == Enum.UserInputType.Keyboard then
        S.OpenKey = input.KeyCode
        keyBtn.Text = "Toggle Key: " .. input.KeyCode.Name
        listening = false
        return
    end
    if input.KeyCode == S.OpenKey then
        setHubVisible(not main.Visible)
    end
end)

-- Start
main.Visible = false
task.defer(function()
    setHubVisible(true)
    switchPage("Farm")
end)
print("[Arise Hub] v3 · " .. S.OpenKey.Name .. " · tween fixed · rank/dungeon hardened")
