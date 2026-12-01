--[[
    ██████╗  █████╗  ██████╗ ██████╗  ██████╗ ██╗     ██╗  ██╗██╗   ██╗██████╗
    ██╔══██╗██╔══██╗██╔════╝ ██╔══██╗██╔═══██╗██║     ██║  ██║██║   ██║██╔══██╗
    ██████╔╝███████║██║  ███╗██║  ██║██║   ██║██║     ███████║██║   ██║██████╔╝
    ██╔══██╗██╔══██║██║   ██║██║  ██║██║   ██║██║     ██╔══██║██║   ██║██╔══██╗
    ██║  ██║██║  ██║╚██████╔╝██████╔╝╚██████╔╝███████╗██║  ██║╚██████╔╝██████╔╝
    ╚═╝  ╚═╝╚═╝  ╚═╝ ╚═════╝ ╚═════╝  ╚═════╝ ╚══════╝╚═╝  ╚═╝ ╚═════╝ ╚═════╝

    RagdolHub — Ragdoll MMA Cheat
    Credits: piresxz
    Executors: Xeno / Volcano / Synapse X / Krnl / Fluxus / Electron / Wave / Solara

    Tudo pelo MENU. Sem keybinds. Menu roxo.
]]

--//------------------------------------------------------------------------
--// Header / credits
--//------------------------------------------------------------------------
local HUB_NAME    = "RagdolHub"
local HUB_AUTHOR  = "piresxz"
local HUB_VERSION = "1.0.0"

--//------------------------------------------------------------------------
--// Palette — purple theme
--//------------------------------------------------------------------------
local THEME = {
    bg        = Color3.fromRGB(16, 12, 22),      -- deep violet-black frame
    header    = Color3.fromRGB(74, 30, 120),     -- royal purple header
    stroke    = Color3.fromRGB(140, 80, 220),    -- accent stroke
    buttonOff = Color3.fromRGB(32, 26, 42),      -- muted purple off
    buttonOn  = Color3.fromRGB(120, 50, 200),    -- bright purple on
    textMain  = Color3.fromRGB(232, 220, 250),   -- soft lavender white
    textSub   = Color3.fromRGB(168, 140, 200),   -- muted lavender
    textOn    = Color3.fromRGB(220, 200, 255),   -- glowing on text
}

--//------------------------------------------------------------------------
--// Executor detection
--//------------------------------------------------------------------------
local EXEC_NAME  = (identifyexecutor and select(1, identifyexecutor())) or "unknown"
local EXEC_LOWER = EXEC_NAME:lower()

local IS_XENO         = EXEC_LOWER:find("xeno") ~= nil
local IS_VOLCANO      = EXEC_LOWER:find("volcano") ~= nil
local HAS_XENO_LIB    = type(Xeno) == "table" and type(Xeno.UI) == "table"

local HAS_GETHUI    = type(gethui) == "function"
local HAS_WRITEFILE = type(writefile) == "function" and type(readfile) == "function"
local HAS_HOOKFN    = type(hookfunction) == "function"
local HAS_GETGENV   = type(getgenv) == "function"

local genv = HAS_GETGENV and getgenv() or _G
genv.RagdolHub = genv.RagdolHub or {}
local STATE = genv.RagdolHub

print(("[%s v%s by %s] exec=%s | xeno=%s | volcano=%s"):format(
    HUB_NAME, HUB_VERSION, HUB_AUTHOR, EXEC_NAME, tostring(IS_XENO), tostring(IS_VOLCANO)))

--//------------------------------------------------------------------------
--// Services / player
--//------------------------------------------------------------------------
local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService       = game:GetService("HttpService")
local CoreGui           = game:GetService("CoreGui")

local LP = Players.LocalPlayer

--//------------------------------------------------------------------------
--// Config
--//------------------------------------------------------------------------
local CFG = {
    AimSmoothness    = 0.18,
    AimPart          = "HumanoidRootPart",
    HitAuraRange     = 8,
    HitAuraRate      = 0.08,
    FlySpeed         = 60,
    GravityValue     = 0,

    -- FILL: name of the game's punch/grab RemoteEvent (use ScanRemotes()).
    PunchRemoteName  = nil,
    GrabRemoteName   = nil,

    ConfigPath       = "ragdolhub_cfg.json",
}

-- every cheat starts OFF. user flips it via menu.
local cheatsOn = {
    AimAssist = false, HitAura = false, RagdollFly = false,
    RagdollGravity = false, Noclip = false, FreezeSelf = false, ESP = false,
}

--//------------------------------------------------------------------------
--// Persistence
--//------------------------------------------------------------------------
local function saveConfig()
    if not HAS_WRITEFILE then return end
    local ok, json = pcall(function()
        return HttpService:JSONEncode({
            CFG = { AimSmoothness = CFG.AimSmoothness, HitAuraRange = CFG.HitAuraRange,
                    FlySpeed = CFG.FlySpeed, PunchRemote = CFG.PunchRemoteName },
            on  = cheatsOn,
        })
    end)
    if ok then pcall(writefile, CFG.ConfigPath, json) end
end

local function loadConfig()
    if not HAS_WRITEFILE then return end
    local ok, content = pcall(readfile, CFG.ConfigPath)
    if not ok or not content or content == "" then return end
    local ok2, parsed = pcall(HttpService.JSONDecode, HttpService, content)
    if not ok2 or type(parsed) ~= "table" then return end
    if parsed.CFG then
        CFG.AimSmoothness   = parsed.CFG.AimSmoothness   or CFG.AimSmoothness
        CFG.HitAuraRange    = parsed.CFG.HitAuraRange    or CFG.HitAuraRange
        CFG.FlySpeed        = parsed.CFG.FlySpeed        or CFG.FlySpeed
        CFG.PunchRemoteName = parsed.CFG.PunchRemote     or CFG.PunchRemoteName
    end
    if parsed.on then
        for k, v in pairs(parsed.on) do
            if cheatsOn[k] ~= nil then cheatsOn[k] = v end
        end
    end
end
loadConfig()

--//------------------------------------------------------------------------
--// Helpers
--//------------------------------------------------------------------------
local function getChar(plr)
    plr = plr or LP
    return plr.Character or plr.CharacterAdded:Wait()
end
local function getHRP(plr)
    local c = getChar(plr)
    return c:FindFirstChild("HumanoidRootPart") or c.PrimaryPart
end
local function getHum(plr)
    return getChar(plr):FindFirstChildOfClass("Humanoid")
end
local function dist(a, b) return (a.Position - b.Position).Magnitude end

local function getTarget()
    local myHRP = getHRP(LP); if not myHRP then return nil end
    local best, bestD = nil, math.huge
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local hrp, hum = getHRP(plr), getHum(plr)
            if hrp and hum and hum.Health > 0 then
                local d = dist(myHRP, hrp)
                if d < bestD then best, bestD = plr, d end
            end
        end
    end
    return best, bestD
end

--//------------------------------------------------------------------------
--// Remotes
--//------------------------------------------------------------------------
function ScanRemotes()
    print("=== RagdolHub remote scan ===")
    for _, obj in ipairs(ReplicatedStorage:GetDescendants()) do
        if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
            print(obj.ClassName, obj:GetFullName())
        end
    end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("RemoteEvent") then print("[WS]", obj:GetFullName()) end
    end
    print("=== end ===")
end

local function autoHookPunch()
    if not HAS_HOOKFN or not CFG.PunchRemoteName then return end
    local remote = ReplicatedStorage:FindFirstChild(CFG.PunchRemoteName, true)
        or workspace:FindFirstChild(CFG.PunchRemoteName, true)
    if not remote then return end
    local oldFire
    oldFire = hookfunction(remote.FireServer, function(self, ...)
        STATE.lastPunchArgs = { ... }
        STATE.lastPunchTime = tick()
        return oldFire(self, ...)
    end)
    STATE.oldFire = oldFire
    print("[RagdolHub] hooked:", remote:GetFullName())
end

local function punch(target)
    if not CFG.PunchRemoteName then return end
    local remote = ReplicatedStorage:FindFirstChild(CFG.PunchRemoteName, true)
        or workspace:FindFirstChild(CFG.PunchRemoteName, true)
    if not remote then return end
    local targHRP = getHRP(target); if not targHRP then return end
    local args = STATE.lastPunchArgs
    if args and #args > 0 then
        local packed = { table.unpack(args) }
        pcall(function() remote:FireServer(table.unpack(packed)) end)
    else
        pcall(function() remote:FireServer(targHRP.Position, target) end)
    end
end

--//------------------------------------------------------------------------
--// Modules
--//------------------------------------------------------------------------
local function aimStep()
    if not cheatsOn.AimAssist then return end
    local target = getTarget(); if not target then return end
    local myHRP  = getHRP(LP)
    local tp     = getChar(target):FindFirstChild(CFG.AimPart)
    if not myHRP or not tp then return end
    local desired = CFrame.lookAt(myHRP.Position, tp.Position)
    myHRP.CFrame = myHRP.CFrame:Lerp(desired, 1 - CFG.AimSmoothness)
end

local lastAura = 0
local function auraStep()
    if not cheatsOn.HitAura then return end
    local now = tick()
    if now - lastAura < CFG.HitAuraRate then return end
    lastAura = now
    local myHRP = getHRP(LP); if not myHRP then return end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local hrp, hum = getHRP(plr), getHum(plr)
            if hrp and hum and hum.Health > 0 and dist(myHRP, hrp) <= CFG.HitAuraRange then
                punch(plr)
            end
        end
    end
end

local flyBV, flyBG
local function setFly(on)
    local hrp = getHRP(LP); if not hrp then return end
    if on then
        if flyBV then flyBV:Destroy() end
        if flyBG then flyBG:Destroy() end
        flyBV = Instance.new("BodyAngularVelocity"); flyBV.MaxAngularVelocity = math.huge; flyBV.Parent = hrp
        flyBG = Instance.new("BodyVelocity"); flyBG.MaxForce = Vector3.one * math.huge; flyBG.Velocity = Vector3.zero; flyBG.Parent = hrp
    else
        if flyBV then flyBV:Destroy() flyBV = nil end
        if flyBG then flyBG:Destroy() flyBG = nil end
    end
end
local function flyStep()
    if not cheatsOn.RagdollFly or not flyBG then return end
    local hrp = getHRP(LP); if not hrp then return end
    local cam = workspace.CurrentCamera
    local mv = Vector3.zero
    if UserInputService:IsKeyDown(Enum.KeyCode.W) then mv += cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.S) then mv -= cam.CFrame.LookVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.A) then mv -= cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.D) then mv += cam.CFrame.RightVector end
    if UserInputService:IsKeyDown(Enum.KeyCode.Space) then mv += Vector3.yAxis end
    if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then mv -= Vector3.yAxis end
    flyBG.Velocity = (mv.Magnitude > 0) and (mv.Unit * CFG.FlySpeed) or Vector3.zero
end

local savedGravity
local function setGravity(on)
    if on then
        savedGravity = savedGravity or workspace.Gravity
        workspace.Gravity = CFG.GravityValue
    elseif savedGravity then
        workspace.Gravity = savedGravity
    end
end

local noclipConn
local function setNoclip(on)
    if on then
        if noclipConn then noclipConn:Disconnect() end
        noclipConn = RunService.Stepped:Connect(function()
            for _, p in ipairs(getChar():GetDescendants()) do
                if p:IsA("BasePart") and p.CanCollide then p.CanCollide = false end
            end
        end)
    elseif noclipConn then
        noclipConn:Disconnect(); noclipConn = nil
    end
end

local freezeState = {}
local function setFreeze(on)
    for _, p in ipairs(getChar():GetDescendants()) do
        if p:IsA("BasePart") then
            if on then freezeState[p] = p.Anchored; p.Anchored = true
            else p.Anchored = freezeState[p] or false end
        end
    end
end

local espCache = {}
local function setESP(on)
    if not on then
        for _, boxes in pairs(espCache) do
            for _, b in ipairs(boxes) do b:Destroy() end
        end
        espCache = {}
        return
    end
    local parent = (HAS_GETHUI and gethui()) or CoreGui or LP:WaitForChild("PlayerGui")
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP and not espCache[plr] then
            espCache[plr] = {}
            for _, p in ipairs(getChar(plr):GetDescendants()) do
                if p:IsA("BasePart") then
                    local sb = Instance.new("SelectionBox")
                    sb.Adornee = p
                    sb.Color3 = Color3.fromRGB(160, 90, 255)  -- purple ESP
                    sb.LineThickness = 0.03
                    sb.Parent = parent
                    table.insert(espCache[plr], sb)
                end
            end
        end
    end
end

--//------------------------------------------------------------------------
--// Toggle dispatcher
--//------------------------------------------------------------------------
local function applyToggle(key, value)
    cheatsOn[key] = (value ~= nil) and value or (not cheatsOn[key])
    if key == "RagdollFly"     then setFly(cheatsOn.RagdollFly) end
    if key == "RagdollGravity" then setGravity(cheatsOn.RagdollGravity) end
    if key == "Noclip"         then setNoclip(cheatsOn.Noclip) end
    if key == "FreezeSelf"     then setFreeze(cheatsOn.FreezeSelf) end
    if key == "ESP"            then setESP(cheatsOn.ESP) end
    saveConfig()
    return cheatsOn[key]
end

--//------------------------------------------------------------------------
--// UI
--//------------------------------------------------------------------------
local gui

local function parentGui()
    if HAS_GETHUI then
        local ok, hui = pcall(gethui)
        if ok and hui then return hui end
    end
    if CoreGui then return CoreGui end
    return LP:WaitForChild("PlayerGui")
end

local function buildXenoUI()
    if not HAS_XENO_LIB then return false end
    local ok, win = pcall(function()
        return Xeno.UI:CreateWindow({
            Title = HUB_NAME,
            Subtitle = "by " .. HUB_AUTHOR .. " | v" .. HUB_VERSION,
            TabWidth = 160,
            Size = UDim2.fromOffset(520, 380),
            Theme = "Dark",
            Acrylic = true,
        })
    end)
    if not ok or not win then return false end
    local ok2, tab = pcall(function() return win:CreateTab({ Title = "Main" }) end)
    if not ok2 or not tab then return false end
    local entries = {
        {"Aim Assist",   "AimAssist"},
        {"Hit Aura",     "HitAura"},
        {"Ragdoll Fly",  "RagdollFly"},
        {"Zero Gravity", "RagdollGravity"},
        {"Noclip",       "Noclip"},
        {"Freeze Self",  "FreezeSelf"},
        {"ESP Box",      "ESP"},
    }
    for _, e in ipairs(entries) do
        pcall(function()
            tab:CreateToggle({
                Title = e[1],
                CurrentValue = cheatsOn[e[2]],
                Flag = e[2],
                Callback = function(v) applyToggle(e[2], v) end,
            })
        end)
    end
    STATE.xenoWindow = win
    return true
end

local function buildRawUI()
    if STATE.gui then pcall(function() STATE.gui:Destroy() end) end

    gui = Instance.new("ScreenGui")
    gui.Name = "RagdolHub"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 9999
    gui.Parent = parentGui()
    STATE.gui = gui

    -- main frame — deep violet
    local frame = Instance.new("Frame")
    frame.Size = UDim2.new(0, 260, 0, 400)
    frame.Position = UDim2.new(0, 20, 0, 20)
    frame.BackgroundColor3 = THEME.bg
    frame.BorderSizePixel = 0
    frame.Active = true
    frame.Parent = gui
    local corner = Instance.new("UICorner"); corner.CornerRadius = UDim.new(0, 8); corner.Parent = frame
    local stroke = Instance.new("UIStroke")
    stroke.Color = THEME.stroke
    stroke.Thickness = 1.5
    stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
    stroke.Parent = frame

    -- header — royal purple
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 44)
    header.BackgroundColor3 = THEME.header
    header.BorderSizePixel = 0
    header.Parent = frame
    local hCorner = Instance.new("UICorner"); hCorner.CornerRadius = UDim.new(0,8); hCorner.Parent = header

    -- title
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -12, 0, 26)
    title.Position = UDim2.new(0, 6, 0, 2)
    title.BackgroundTransparency = 1
    title.Text = HUB_NAME .. " — " .. EXEC_NAME
    title.Font = Enum.Font.GothamBold; title.TextSize = 16
    title.TextColor3 = THEME.textMain
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    -- credits
    local credits = Instance.new("TextLabel")
    credits.Size = UDim2.new(1, -12, 0, 14)
    credits.Position = UDim2.new(0, 6, 0, 26)
    credits.BackgroundTransparency = 1
    credits.Text = "by " .. HUB_AUTHOR .. " | v" .. HUB_VERSION
    credits.Font = Enum.Font.Code; credits.TextSize = 11
    credits.TextColor3 = THEME.textSub
    credits.TextXAlignment = Enum.TextXAlignment.Left
    credits.Parent = header

    -- content
    local content = Instance.new("Frame")
    content.Size = UDim2.new(1, -12, 1, -52)
    content.Position = UDim2.new(0, 6, 0, 48)
    content.BackgroundTransparency = 1
    content.Parent = frame
    local cList = Instance.new("UIListLayout"); cList.Padding = UDim.new(0, 6); cList.Parent = content

    local list = {
        {"Aim Assist",   "AimAssist"},
        {"Hit Aura",     "HitAura"},
        {"Ragdoll Fly",  "RagdollFly"},
        {"Zero Gravity", "RagdollGravity"},
        {"Noclip",       "Noclip"},
        {"Freeze",       "FreezeSelf"},
        {"ESP Box",      "ESP"},
    }
    local btnMap = {}
    for _, t in ipairs(list) do
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, 0, 0, 36)
        btn.BackgroundColor3 = cheatsOn[t[2]] and THEME.buttonOn or THEME.buttonOff
        btn.BorderSizePixel = 0
        btn.AutoButtonColor = false
        btn.Font = Enum.Font.GothamMedium; btn.TextSize = 14
        btn.TextColor3 = THEME.textMain
        btn.Text = t[1]
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = content
        local bCorner = Instance.new("UICorner"); bCorner.CornerRadius = UDim.new(0,6); bCorner.Parent = btn
        local bPad = Instance.new("UIPadding"); bPad.PaddingLeft = UDim.new(0, 12); bPad.Parent = btn

        -- ON/OFF label right side
        local stateLbl = Instance.new("TextLabel")
        stateLbl.Size = UDim2.new(0, 44, 1, 0)
        stateLbl.Position = UDim2.new(1, -48, 0, 0)
        stateLbl.BackgroundTransparency = 1
        stateLbl.Font = Enum.Font.GothamBold; stateLbl.TextSize = 12
        stateLbl.TextColor3 = cheatsOn[t[2]] and THEME.textOn or THEME.textSub
        stateLbl.Text = cheatsOn[t[2]] and "ON" or "OFF"
        stateLbl.TextXAlignment = Enum.TextXAlignment.Right
        stateLbl.Parent = btn

        local function refresh(v)
            local on = (v ~= nil) and v or cheatsOn[t[2]]
            btn.BackgroundColor3 = on and THEME.buttonOn or THEME.buttonOff
            stateLbl.Text = on and "ON" or "OFF"
            stateLbl.TextColor3 = on and THEME.textOn or THEME.textSub
        end
        btn.MouseButton1Click:Connect(function()
            local v = applyToggle(t[2])
            refresh(v)
        end)
        btnMap[t[2]] = { btn = btn, refresh = refresh }
    end
    STATE.btnMap = btnMap

    -- drag by header
    local dragging, dragStart, startPos
    header.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging = true; dragStart = i.Position; startPos = frame.Position
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - dragStart
            frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                                       startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end)
    UserInputService.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end)
end

local function buildUI()
    if IS_XENO and buildXenoUI() then
        print("[" .. HUB_NAME .. "] Xeno.UI window created.")
        return
    end
    if IS_VOLCANO then
        print("[" .. HUB_NAME .. "] Volcano detected — raw ScreenGui.")
    end
    buildRawUI()
end

--//------------------------------------------------------------------------
--// Loops — cheats only act when their flag is ON
--//------------------------------------------------------------------------
if STATE.loopConn then STATE.loopConn:Disconnect() end
if STATE.auraConn then STATE.auraConn:Disconnect() end
STATE.loopConn = RunService.RenderStepped:Connect(function()
    aimStep(); flyStep()
end)
STATE.auraConn = RunService.Heartbeat:Connect(auraStep)

--//------------------------------------------------------------------------
--// Boot
--//------------------------------------------------------------------------
buildUI()
autoHookPunch()

-- anti-clone guard
if not STATE.cloneWatch then
    STATE.cloneWatch = RunService.Heartbeat:Connect(function()
        local cg = parentGui(); if not cg then return end
        for _, g in ipairs(cg:GetChildren()) do
            if g ~= gui and g.Name == "RagdolHub" then g:Destroy() end
        end
    end)
end

print(("[%s v%s] loaded. menu only (no keybinds). purple theme. credits: %s")
    :format(HUB_NAME, HUB_VERSION, HUB_AUTHOR))
