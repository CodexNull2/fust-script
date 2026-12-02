-- FUST ELITE + TUNG TUNG SAHUR TEST DUMMY
-- Professional dark UI • Instant Lock • No Recoil • ESP Test Character

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

----------------------------------------------------------------
-- SETTINGS
----------------------------------------------------------------
local Settings = {
    ESPEnabled = true,
    BoxESP = true,
    NameESP = true,
    DistanceESP = true,
    HealthESP = true,
    ArmorESP = true,
    GunESP = true,
    TracerESP = false,
    TeamCheck = true,
    ThroughWalls = false,
    MaxDistance = 2500,

    AimbotEnabled = true,
    AimMode = 1,
    AimKey = Enum.UserInputType.MouseButton2,
    AimPart = "Head",
    FOV = 140,
    Smoothness = 0.17,
    InstantLock = true,
    Prediction = 0.06,
    NoRecoil = true,
}

local ModeNames = {[1] = "HOLD", [2] = "PRESS LOCK", [3] = "AUTOMATIC"}

----------------------------------------------------------------
-- STATE
----------------------------------------------------------------
local Drawings = {}
local Holding = false
local LockedTarget = nil
local GuiOpen = true
local TestDummy = nil

local function SafeDrawing(class)
    local ok, obj = pcall(Drawing.new, class)
    return ok and obj or nil
end

local FOVCircle = SafeDrawing("Circle")
if FOVCircle then
    FOVCircle.Thickness = 1.2
    FOVCircle.NumSides = 64
    FOVCircle.Radius = Settings.FOV
    FOVCircle.Filled = false
    FOVCircle.Visible = false
    FOVCircle.Color = Color3.fromRGB(0, 210, 255)
    FOVCircle.Transparency = 0.5
end

----------------------------------------------------------------
-- UTILS
----------------------------------------------------------------
local function IsAlive(p)
    local ok, r = pcall(function()
        local c = p.Character
        if not c then return false end
        local h = c:FindFirstChildOfClass("Humanoid")
        return h and h.Health > 0
    end)
    return ok and r
end

local function IsEnemy(p)
    if not Settings.TeamCheck then return true end
    local ok, r = pcall(function()
        if not LocalPlayer.Team or not p.Team then return true end
        return LocalPlayer.Team ~= p.Team
    end)
    return ok and r
end

local function W2S(pos)
    local ok, s, on = pcall(function() return Camera:WorldToViewportPoint(pos) end)
    if not ok then return Vector2.zero, false, 0 end
    return Vector2.new(s.X, s.Y), on, s.Z
end

local function GetTool(p)
    local ok, n = pcall(function()
        local c = p.Character
        if not c then return "None" end
        local t = c:FindFirstChildOfClass("Tool")
        return t and t.Name or "None"
    end)
    return ok and n or "None"
end

local function GetArmor(p)
    local ok, v = pcall(function()
        local c = p.Character
        if not c then return 0 end
        local a = c:FindFirstChild("Armor") or c:FindFirstChild("Armour")
        if not a and c:FindFirstChild("Humanoid") then
            a = c.Humanoid:FindFirstChild("Armor")
        end
        if a and (a:IsA("NumberValue") or a:IsA("IntValue")) then
            return math.floor(a.Value)
        end
        if c:FindFirstChildOfClass("ForceField") then return 100 end
        return 0
    end)
    return ok and v or 0
end

local function GetClosest()
    local closest, best = nil, Settings.FOV
    local mouse = UserInputService:GetMouseLocation()

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and IsAlive(p) and IsEnemy(p) then
            local c = p.Character
            if not c then continue end
            local part = c:FindFirstChild(Settings.AimPart) or c:FindFirstChild("HumanoidRootPart")
            if not part then continue end

            local sp, on = W2S(part.Position)
            if on then
                local d = (Vector2.new(sp.X, sp.Y) - mouse).Magnitude
                if d < best then
                    if not Settings.ThroughWalls then
                        local origin = Camera.CFrame.Position
                        local dir = part.Position - origin
                        local params = RaycastParams.new()
                        params.FilterDescendantsInstances = {LocalPlayer.Character, c}
                        params.FilterType = Enum.RaycastFilterType.Exclude
                        if workspace:Raycast(origin, dir, params) then continue end
                    end
                    closest = p
                    best = d
                end
            end
        end
    end
    return closest
end

----------------------------------------------------------------
-- TUNG TUNG SAHUR TEST DUMMY
----------------------------------------------------------------
local function SpawnTungTung()
    if TestDummy and TestDummy.Parent then
        TestDummy:Destroy()
        TestDummy = nil
        return
    end

    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("HumanoidRootPart") then return end

    local dummy = Instance.new("Model")
    dummy.Name = "TungTungSahur"

    -- HumanoidRootPart
    local hrp = Instance.new("Part")
    hrp.Name = "HumanoidRootPart"
    hrp.Size = Vector3.new(2, 2, 1)
    hrp.Transparency = 1
    hrp.CanCollide = false
    hrp.Anchored = true
    hrp.CFrame = char.HumanoidRootPart.CFrame * CFrame.new(0, 0, -12)
    hrp.Parent = dummy

    -- Head
    local head = Instance.new("Part")
    head.Name = "Head"
    head.Size = Vector3.new(1.8, 1.8, 1.8)
    head.BrickColor = BrickColor.new("Institutional white")
    head.Material = Enum.Material.SmoothPlastic
    head.CanCollide = false
    head.Anchored = true
    head.CFrame = hrp.CFrame * CFrame.new(0, 2.2, 0)
    head.Parent = dummy

    -- Face
    local face = Instance.new("Decal")
    face.Texture = "rbxasset://textures/face.png"
    face.Parent = head

    -- Torso (tall thin body like the meme)
    local torso = Instance.new("Part")
    torso.Name = "Torso"
    torso.Size = Vector3.new(1.6, 3.4, 1.1)
    torso.BrickColor = BrickColor.new("Brown")
    torso.Material = Enum.Material.Wood
    torso.CanCollide = false
    torso.Anchored = true
    torso.CFrame = hrp.CFrame * CFrame.new(0, 0.2, 0)
    torso.Parent = dummy

    -- Arms
    for _, side in ipairs({-1, 1}) do
        local arm = Instance.new("Part")
        arm.Name = side == -1 and "Left Arm" or "Right Arm"
        arm.Size = Vector3.new(0.6, 2.8, 0.6)
        arm.BrickColor = BrickColor.new("Brown")
        arm.Material = Enum.Material.Wood
        arm.CanCollide = false
        arm.Anchored = true
        arm.CFrame = hrp.CFrame * CFrame.new(side * 1.3, 0.3, 0)
        arm.Parent = dummy
    end

    -- Legs
    for _, side in ipairs({-1, 1}) do
        local leg = Instance.new("Part")
        leg.Name = side == -1 and "Left Leg" or "Right Leg"
        leg.Size = Vector3.new(0.7, 2.6, 0.7)
        leg.BrickColor = BrickColor.new("Brown")
        leg.Material = Enum.Material.Wood
        leg.CanCollide = false
        leg.Anchored = true
        leg.CFrame = hrp.CFrame * CFrame.new(side * 0.45, -2.4, 0)
        leg.Parent = dummy
    end

    -- Humanoid
    local hum = Instance.new("Humanoid")
    hum.MaxHealth = 150
    hum.Health = 150
    hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
    hum.Parent = dummy

    -- Fake Armor value
    local armor = Instance.new("NumberValue")
    armor.Name = "Armor"
    armor.Value = 85
    armor.Parent = dummy

    -- Fake gun
    local tool = Instance.new("Tool")
    tool.Name = "Sahur Blaster"
    tool.RequiresHandle = false
    tool.Parent = dummy

    -- Name tag feel
    dummy.PrimaryPart = hrp
    dummy.Parent = workspace

    TestDummy = dummy

    -- Make ESP treat it like a player by creating a fake player entry
    -- We manually add drawings for it
    CreateESP({
        Name = "Tung Tung Sahur",
        Character = dummy,
        Team = nil
    })

    -- Keep the dummy alive in drawings by overriding IsAlive for it
    print("[FUST] Tung Tung Sahur spawned for ESP testing")
end

-- Override helpers so the dummy works with ESP
local RealIsAlive = IsAlive
IsAlive = function(p)
    if typeof(p) == "table" and p.Name == "Tung Tung Sahur" then
        return TestDummy and TestDummy.Parent ~= nil
    end
    return RealIsAlive(p)
end

local RealIsEnemy = IsEnemy
IsEnemy = function(p)
    if typeof(p) == "table" and p.Name == "Tung Tung Sahur" then
        return true
    end
    return RealIsEnemy(p)
end

----------------------------------------------------------------
-- ESP
----------------------------------------------------------------
local function CreateESP(p)
    if Drawings[p] then return end
    local box = SafeDrawing("Square")
    local name = SafeDrawing("Text")
    local info = SafeDrawing("Text")
    local hp = SafeDrawing("Line")
    local tr = SafeDrawing("Line")
    if not (box and name and info and hp) then return end

    box.Thickness = 1.2 box.Filled = false box.Visible = false
    name.Size = 15 name.Center = true name.Outline = true name.Visible = false
    info.Size = 13 info.Center = true info.Outline = true info.Visible = false
    hp.Thickness = 2.5 hp.Visible = false
    if tr then tr.Thickness = 1.2 tr.Visible = false end

    Drawings[p] = {Box = box, Name = name, Info = info, Health = hp, Tracer = tr, IsDummy = typeof(p) == "table"}
end

local function RemoveESP(p)
    local d = Drawings[p]
    if not d then return end
    for _, o in pairs(d) do
        if typeof(o) ~= "boolean" then
            pcall(function() if o then o:Remove() end end)
        end
    end
    Drawings[p] = nil
end

local function UpdateESP()
    for p, d in pairs(Drawings) do
        pcall(function()
            local isDummy = d.IsDummy
            local char, hum, hrp

            if isDummy then
                if not TestDummy or not TestDummy.Parent then
                    d.Box.Visible = false d.Name.Visible = false d.Info.Visible = false
                    d.Health.Visible = false if d.Tracer then d.Tracer.Visible = false end
                    return
                end
                char = TestDummy
                hum = char:FindFirstChildOfClass("Humanoid")
                hrp = char:FindFirstChild("HumanoidRootPart")
            else
                if not IsAlive(p) or not Settings.ESPEnabled then
                    d.Box.Visible = false d.Name.Visible = false d.Info.Visible = false
                    d.Health.Visible = false if d.Tracer then d.Tracer.Visible = false end
                    return
                end
                char = p.Character
                hum = char and char:FindFirstChildOfClass("Humanoid")
                hrp = char and char:FindFirstChild("HumanoidRootPart")
            end

            if not hrp or not hum then
                d.Box.Visible = false
                return
            end

            local pos, on, depth = W2S(hrp.Position)
            if not on or depth > Settings.MaxDistance then
                d.Box.Visible = false d.Name.Visible = false d.Info.Visible = false
                d.Health.Visible = false if d.Tracer then d.Tracer.Visible = false end
                return
            end

            local head = char:FindFirstChild("Head")
            local headPos = head and W2S(head.Position) or pos
            local footPos = W2S(hrp.Position - Vector3.new(0, 3.2, 0))
            local height = math.abs(headPos.Y - footPos.Y)
            local width = height / 1.9
            local col = Color3.fromRGB(255, 70, 70)
            if isDummy then col = Color3.fromRGB(0, 220, 255) end

            if Settings.BoxESP then
                d.Box.Size = Vector2.new(width, height)
                d.Box.Position = Vector2.new(pos.X - width/2, headPos.Y)
                d.Box.Color = col
                d.Box.Visible = true
            else d.Box.Visible = false end

            if Settings.NameESP then
                d.Name.Text = isDummy and "Tung Tung Sahur" or p.Name
                d.Name.Position = Vector2.new(pos.X, headPos.Y - 18)
                d.Name.Color = col
                d.Name.Visible = true
            else d.Name.Visible = false end

            local lines = {}
            if Settings.DistanceESP then
                table.insert(lines, math.floor((hrp.Position - Camera.CFrame.Position).Magnitude) .. "m")
            end
            if Settings.ArmorESP then
                local a = isDummy and 85 or GetArmor(p)
                if a > 0 then table.insert(lines, "AR " .. a) end
            end
            if Settings.GunESP then
                local g = isDummy and "Sahur Blaster" or GetTool(p)
                if g ~= "None" then table.insert(lines, g) end
            end
            if #lines > 0 then
                d.Info.Text = table.concat(lines, "  |  ")
                d.Info.Position = Vector2.new(pos.X, footPos.Y + 5)
                d.Info.Color = col
                d.Info.Visible = true
            else d.Info.Visible = false end

            if Settings.HealthESP then
                local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                local bar = height * pct
                d.Health.From = Vector2.new(pos.X - width/2 - 6, headPos.Y + height)
                d.Health.To = Vector2.new(pos.X - width/2 - 6, headPos.Y + height - bar)
                d.Health.Color = Color3.fromRGB(255*(1-pct), 255*pct, 55)
                d.Health.Visible = true
            else d.Health.Visible = false end

            if Settings.TracerESP and d.Tracer then
                d.Tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
                d.Tracer.To = Vector2.new(pos.X, footPos.Y)
                d.Tracer.Color = col
                d.Tracer.Visible = true
            elseif d.Tracer then d.Tracer.Visible = false end
        end)
    end
end

----------------------------------------------------------------
-- AIMBOT + NO RECOIL
----------------------------------------------------------------
local function ShouldAim()
    if not Settings.AimbotEnabled then return false end
    if Settings.AimMode == 1 then return Holding end
    if Settings.AimMode == 2 then return LockedTarget and IsAlive(LockedTarget) end
    if Settings.AimMode == 3 then return true end
    return false
end

local function Aimbot()
    if not ShouldAim() then
        if FOVCircle then FOVCircle.Visible = false end
        return
    end
    if FOVCircle then
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Radius = Settings.FOV
        FOVCircle.Visible = true
    end

    local target = (Settings.AimMode == 2 and LockedTarget and IsAlive(LockedTarget)) and LockedTarget or GetClosest()
    if not target then return end

    pcall(function()
        local c = target.Character
        if not c then return end
        local part = c:FindFirstChild(Settings.AimPart) or c:FindFirstChild("HumanoidRootPart")
        if not part then return end

        local vel = part.AssemblyLinearVelocity or Vector3.zero
        local pred = part.Position + vel * Settings.Prediction
        local screen = Camera:WorldToViewportPoint(pred)
        local mouse = UserInputService:GetMouseLocation()
        local delta = Vector2.new(screen.X - mouse.X, screen.Y - mouse.Y)

        if Settings.InstantLock then
            mousemoverel(delta.X, delta.Y)
        else
            mousemoverel(delta.X * Settings.Smoothness, delta.Y * Settings.Smoothness)
        end
    end)
end

local function NoRecoil()
    if not Settings.NoRecoil then return end
    pcall(function()
        local c = LocalPlayer.Character
        if not c or not c:FindFirstChildOfClass("Tool") then return end
        local cur = Camera.CFrame
        local look = cur.LookVector
        local flat = Vector3.new(look.X, math.clamp(look.Y, -0.8, 0.8), look.Z).Unit
        Camera.CFrame = cur:Lerp(CFrame.new(cur.Position, cur.Position + flat), 0.42)
    end)
end

----------------------------------------------------------------
-- ELITE GUI
----------------------------------------------------------------
local function CreateEliteGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FustElite"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 250

    pcall(function()
        if gethui then gui.Parent = gethui() else gui.Parent = CoreGui end
    end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(0, 330, 0, 580)
    Main.Position = UDim2.new(0, 45, 0.5, -290)
    Main.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    Main.Parent = gui

    local mainCorner = Instance.new("UICorner")
    mainCorner.CornerRadius = UDim.new(0, 14)
    mainCorner.Parent = Main

    local glow = Instance.new("UIStroke")
    glow.Color = Color3.fromRGB(0, 190, 255)
    glow.Thickness = 1.8
    glow.Transparency = 0.3
    glow.Parent = Main

    -- Top accent bar
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(1, 0, 0, 4)
    accent.BackgroundColor3 = Color3.fromRGB(0, 200, 255)
    accent.BorderSizePixel = 0
    accent.Parent = Main

    local grad = Instance.new("UIGradient")
    grad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 100, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 230, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 100, 255))
    })
    grad.Parent = accent

    -- Header
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 56)
    header.BackgroundColor3 = Color3.fromRGB(7, 7, 11)
    header.BorderSizePixel = 0
    header.Parent = Main

    local hCorner = Instance.new("UICorner")
    hCorner.CornerRadius = UDim.new(0, 14)
    hCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -24, 0, 28)
    title.Position = UDim2.new(0, 18, 0, 8)
    title.BackgroundTransparency = 1
    title.Text = "FUST"
    title.TextColor3 = Color3.fromRGB(0, 210, 255)
    title.TextSize = 24
    title.Font = Enum.Font.GothamBlack
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local sub = Instance.new("TextLabel")
    sub.Size = UDim2.new(1, -24, 0, 16)
    sub.Position = UDim2.new(0, 18, 0, 36)
    sub.BackgroundTransparency = 1
    sub.Text = "ELITE  •  TUNG TUNG EDITION"
    sub.TextColor3 = Color3.fromRGB(90, 100, 120)
    sub.TextSize = 11
    sub.Font = Enum.Font.Gotham
    sub.TextXAlignment = Enum.TextXAlignment.Left
    sub.Parent = header

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Size = UDim2.new(1, -36, 0, 18)
    status.Position = UDim2.new(0, 18, 0, 64)
    status.BackgroundTransparency = 1
    status.Text = "Aimbot  ON   •   Mode  HOLD"
    status.TextColor3 = Color3.fromRGB(160, 175, 195)
    status.TextSize = 12
    status.Font = Enum.Font.GothamMedium
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = Main

    local function section(text, y)
        local s = Instance.new("TextLabel")
        s.Size = UDim2.new(1, -36, 0, 16)
        s.Position = UDim2.new(0, 18, 0, y)
        s.BackgroundTransparency = 1
        s.Text = text
        s.TextColor3 = Color3.fromRGB(0, 190, 255)
        s.TextSize = 11
        s.Font = Enum.Font.GothamBold
        s.TextXAlignment = Enum.TextXAlignment.Left
        s.Parent = Main
    end

    local function makeToggle(name, y, default, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -36, 0, 29)
        btn.Position = UDim2.new(0, 18, 0, y)
        btn.BackgroundColor3 = default and Color3.fromRGB(16, 38, 52) or Color3.fromRGB(20, 22, 28)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = btn

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -48, 1, 0)
        label.Position = UDim2.new(0, 12, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = name
        label.TextColor3 = Color3.fromRGB(225, 230, 240)
        label.TextSize = 13
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = btn

        local ind = Instance.new("Frame")
        ind.Size = UDim2.new(0, 9, 0, 9)
        ind.Position = UDim2.new(1, -24, 0.5, -4.5)
        ind.BackgroundColor3 = default and Color3.fromRGB(0, 220, 255) or Color3.fromRGB(55, 60, 70)
        ind.BorderSizePixel = 0
        ind.Parent = btn
        local indC = Instance.new("UICorner")
        indC.CornerRadius = UDim.new(1, 0)
        indC.Parent = ind

        local state = default
        btn.MouseButton1Click:Connect(function()
            state = not state
            TweenService:Create(ind, TweenInfo.new(0.2), {
                BackgroundColor3 = state and Color3.fromRGB(0, 220, 255) or Color3.fromRGB(55, 60, 70)
            }):Play()
            TweenService:Create(btn, TweenInfo.new(0.2), {
                BackgroundColor3 = state and Color3.fromRGB(16, 38, 52) or Color3.fromRGB(20, 22, 28)
            }):Play()
            cb(state)
        end)
    end

    local function makeButton(name, y, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -36, 0, 30)
        btn.Position = UDim2.new(0, 18, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(20, 22, 28)
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(225, 230, 240)
        btn.TextSize = 13
        btn.Font = Enum.Font.GothamMedium
        btn.AutoButtonColor = false
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 7)
        c.Parent = btn

        btn.MouseButton1Click:Connect(cb)
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(28, 32, 42)}):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(20, 22, 28)}):Play()
        end)
    end

    section("VISUALS", 90)
    makeToggle("ESP Master", 110, true, function(v) Settings.ESPEnabled = v end)
    makeToggle("Box ESP", 143, true, function(v) Settings.BoxESP = v end)
    makeToggle("Name Tags", 176, true, function(v) Settings.NameESP = v end)
    makeToggle("Health Bar", 209, true, function(v) Settings.HealthESP = v end)
    makeToggle("Armor + Weapon", 242, true, function(v) Settings.ArmorESP = v Settings.GunESP = v end)
    makeToggle("Tracers", 275, false, function(v) Settings.TracerESP = v end)

    section("COMBAT", 312)
    makeToggle("Aimbot", 332, true, function(v) Settings.AimbotEnabled = v end)
    makeToggle("Instant Lock", 365, true, function(v) Settings.InstantLock = v end)
    makeToggle("No Recoil", 398, true, function(v) Settings.NoRecoil = v end)
    makeToggle("Through Walls", 431, false, function(v) Settings.ThroughWalls = v end)
    makeToggle("Team Check", 464, true, function(v) Settings.TeamCheck = v end)

    makeButton("  CYCLE AIM MODE", 502, function()
        Settings.AimMode = Settings.AimMode % 3 + 1
        LockedTarget = nil
        status.Text = "Aimbot  " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "   •   Mode  " .. ModeNames[Settings.AimMode]
    end)

    makeButton("  SPAWN TUNG TUNG SAHUR", 536, function()
        SpawnTungTung()
    end)

    local foot = Instance.new("TextLabel")
    foot.Size = UDim2.new(1, -36, 0, 16)
    foot.Position = UDim2.new(0, 18, 1, -26)
    foot.BackgroundTransparency = 1
    foot.Text = "Right Shift  •  Toggle Menu"
    foot.TextColor3 = Color3.fromRGB(75, 80, 95)
    foot.TextSize = 11
    foot.Font = Enum.Font.Gotham
    foot.Parent = Main

    -- open animation
    Main.BackgroundTransparency = 1
    TweenService:Create(Main, TweenInfo.new(0.4, Enum.EasingStyle.Quint), {BackgroundTransparency = 0}):Play()

    -- pulse glow
    task.spawn(function()
        while Main and Main.Parent do
            TweenService:Create(glow, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.12}):Play()
            task.wait(1.6)
            TweenService:Create(glow, TweenInfo.new(1.6, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.42}):Play()
            task.wait(1.6)
        end
    end)

    return Main, status
end

local MainFrame, StatusLabel = CreateEliteGUI()

----------------------------------------------------------------
-- INPUT
----------------------------------------------------------------
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end

    if input.KeyCode == Enum.KeyCode.RightShift then
        GuiOpen = not GuiOpen
        MainFrame.Visible = GuiOpen
    end

    if GuiOpen then
        local step = 15
        if input.KeyCode == Enum.KeyCode.Left then
            MainFrame.Position = MainFrame.Position - UDim2.new(0, step, 0, 0)
        elseif input.KeyCode == Enum.KeyCode.Right then
            MainFrame.Position = MainFrame.Position + UDim2.new(0, step, 0, 0)
        elseif input.KeyCode == Enum.KeyCode.Up then
            MainFrame.Position = MainFrame.Position - UDim2.new(0, 0, 0, step)
        elseif input.KeyCode == Enum.KeyCode.Down then
            MainFrame.Position = MainFrame.Position + UDim2.new(0, 0, 0, step)
        end
    end

    if Settings.AimMode == 1 and input.UserInputType == Settings.AimKey then Holding = true end
    if Settings.AimMode == 2 and input.UserInputType == Settings.AimKey then
        if LockedTarget then LockedTarget = nil else LockedTarget = GetClosest() end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Settings.AimKey then Holding = false end
end)

----------------------------------------------------------------
-- MAIN
----------------------------------------------------------------
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then task.spawn(CreateESP, p) end
end
Players.PlayerAdded:Connect(function(p) task.wait(0.5) CreateESP(p) end)
Players.PlayerRemoving:Connect(RemoveESP)

RunService.RenderStepped:Connect(function()
    pcall(UpdateESP)
    pcall(Aimbot)
    pcall(NoRecoil)
    if StatusLabel then
        StatusLabel.Text = "Aimbot  " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "   •   Mode  " .. ModeNames[Settings.AimMode]
    end
end)

print("[FUST ELITE] Tung Tung Sahur edition loaded")
print("Click 'SPAWN TUNG TUNG SAHUR' in the menu to test ESP")
