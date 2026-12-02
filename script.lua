-- FUST ELITE
-- Professional dark UI • Instant Lock • No Recoil • ESP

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
    MaxDistance = 2200,

    AimbotEnabled = true,
    AimMode = 1,               -- 1 Hold | 2 Press Lock | 3 Automatic
    AimKey = Enum.UserInputType.MouseButton2,
    AimPart = "Head",
    FOV = 135,
    Smoothness = 0.18,
    InstantLock = true,
    Prediction = 0.07,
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

local function SafeDrawing(class)
    local ok, obj = pcall(Drawing.new, class)
    return ok and obj or nil
end

local FOVCircle = SafeDrawing("Circle")
if FOVCircle then
    FOVCircle.Thickness = 1
    FOVCircle.NumSides = 64
    FOVCircle.Radius = Settings.FOV
    FOVCircle.Filled = false
    FOVCircle.Visible = false
    FOVCircle.Color = Color3.fromRGB(0, 200, 255)
    FOVCircle.Transparency = 0.55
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

    box.Thickness = 1 box.Filled = false box.Visible = false
    name.Size = 14 name.Center = true name.Outline = true name.Visible = false
    info.Size = 12 info.Center = true info.Outline = true info.Visible = false
    hp.Thickness = 2 hp.Visible = false
    if tr then tr.Thickness = 1 tr.Visible = false end

    Drawings[p] = {Box = box, Name = name, Info = info, Health = hp, Tracer = tr}
end

local function RemoveESP(p)
    local d = Drawings[p]
    if not d then return end
    for _, o in pairs(d) do pcall(function() if o then o:Remove() end end) end
    Drawings[p] = nil
end

local function UpdateESP()
    for p, d in pairs(Drawings) do
        pcall(function()
            if not IsAlive(p) or not Settings.ESPEnabled then
                d.Box.Visible = false d.Name.Visible = false d.Info.Visible = false
                d.Health.Visible = false if d.Tracer then d.Tracer.Visible = false end
                return
            end

            local c = p.Character
            local hrp = c and c:FindFirstChild("HumanoidRootPart")
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if not hrp or not hum then d.Box.Visible = false return end

            local pos, on, depth = W2S(hrp.Position)
            if not on or depth > Settings.MaxDistance then
                d.Box.Visible = false d.Name.Visible = false d.Info.Visible = false
                d.Health.Visible = false if d.Tracer then d.Tracer.Visible = false end
                return
            end

            local head = c:FindFirstChild("Head")
            local headPos = head and W2S(head.Position) or pos
            local footPos = W2S(hrp.Position - Vector3.new(0, 3, 0))
            local height = math.abs(headPos.Y - footPos.Y)
            local width = height / 2
            local col = IsEnemy(p) and Color3.fromRGB(255, 70, 70) or Color3.fromRGB(70, 220, 120)

            if Settings.BoxESP then
                d.Box.Size = Vector2.new(width, height)
                d.Box.Position = Vector2.new(pos.X - width/2, headPos.Y)
                d.Box.Color = col d.Box.Visible = true
            else d.Box.Visible = false end

            if Settings.NameESP then
                d.Name.Text = p.Name
                d.Name.Position = Vector2.new(pos.X, headPos.Y - 17)
                d.Name.Color = col d.Name.Visible = true
            else d.Name.Visible = false end

            local lines = {}
            if Settings.DistanceESP then table.insert(lines, math.floor((hrp.Position - Camera.CFrame.Position).Magnitude).."m") end
            if Settings.ArmorESP then
                local a = GetArmor(p)
                if a > 0 then table.insert(lines, "AR "..a) end
            end
            if Settings.GunESP then
                local g = GetTool(p)
                if g ~= "None" then table.insert(lines, g) end
            end
            if #lines > 0 then
                d.Info.Text = table.concat(lines, "  |  ")
                d.Info.Position = Vector2.new(pos.X, footPos.Y + 4)
                d.Info.Color = col d.Info.Visible = true
            else d.Info.Visible = false end

            if Settings.HealthESP then
                local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                local bar = height * pct
                d.Health.From = Vector2.new(pos.X - width/2 - 6, headPos.Y + height)
                d.Health.To = Vector2.new(pos.X - width/2 - 6, headPos.Y + height - bar)
                d.Health.Color = Color3.fromRGB(255*(1-pct), 255*pct, 60)
                d.Health.Visible = true
            else d.Health.Visible = false end

            if Settings.TracerESP and d.Tracer then
                d.Tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
                d.Tracer.To = Vector2.new(pos.X, footPos.Y)
                d.Tracer.Color = col d.Tracer.Visible = true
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
        local flat = Vector3.new(look.X, math.clamp(look.Y, -0.82, 0.82), look.Z).Unit
        Camera.CFrame = cur:Lerp(CFrame.new(cur.Position, cur.Position + flat), 0.4)
    end)
end

----------------------------------------------------------------
-- FANCY GUI
----------------------------------------------------------------
local function CreateEliteGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FustElite"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 200

    pcall(function()
        if gethui then gui.Parent = gethui() else gui.Parent = CoreGui end
    end)
    if not gui.Parent then gui.Parent = LocalPlayer:WaitForChild("PlayerGui") end

    -- Main container
    local Main = Instance.new("Frame")
    Main.Name = "Main"
    Main.Size = UDim2.new(0, 320, 0, 540)
    Main.Position = UDim2.new(0, 50, 0.5, -270)
    Main.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
    Main.BorderSizePixel = 0
    Main.ClipsDescendants = true
    Main.Parent = gui

    local mainCorner = Instance.new("UICorner")
    mainCorner.CornerRadius = UDim.new(0, 12)
    mainCorner.Parent = Main

    -- Outer glow stroke
    local glow = Instance.new("UIStroke")
    glow.Color = Color3.fromRGB(0, 180, 255)
    glow.Thickness = 1.6
    glow.Transparency = 0.35
    glow.Parent = Main

    -- Animated accent line at top
    local accent = Instance.new("Frame")
    accent.Size = UDim2.new(1, 0, 0, 3)
    accent.BackgroundColor3 = Color3.fromRGB(0, 190, 255)
    accent.BorderSizePixel = 0
    accent.Parent = Main

    local accentGrad = Instance.new("UIGradient")
    accentGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(0, 120, 255)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(0, 220, 255)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(0, 120, 255))
    })
    accentGrad.Parent = accent

    -- Header
    local header = Instance.new("Frame")
    header.Size = UDim2.new(1, 0, 0, 52)
    header.BackgroundColor3 = Color3.fromRGB(8, 8, 12)
    header.BorderSizePixel = 0
    header.Parent = Main

    local headerCorner = Instance.new("UICorner")
    headerCorner.CornerRadius = UDim.new(0, 12)
    headerCorner.Parent = header

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -30, 0, 28)
    title.Position = UDim2.new(0, 16, 0, 6)
    title.BackgroundTransparency = 1
    title.Text = "FUST"
    title.TextColor3 = Color3.fromRGB(0, 200, 255)
    title.TextSize = 22
    title.Font = Enum.Font.GothamBlack
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = header

    local subtitle = Instance.new("TextLabel")
    subtitle.Size = UDim2.new(1, -30, 0, 16)
    subtitle.Position = UDim2.new(0, 16, 0, 32)
    subtitle.BackgroundTransparency = 1
    subtitle.Text = "ELITE  •  COMBAT SUITE"
    subtitle.TextColor3 = Color3.fromRGB(100, 110, 130)
    subtitle.TextSize = 11
    subtitle.Font = Enum.Font.Gotham
    subtitle.TextXAlignment = Enum.TextXAlignment.Left
    subtitle.Parent = header

    -- Status
    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Size = UDim2.new(1, -32, 0, 18)
    status.Position = UDim2.new(0, 16, 0, 58)
    status.BackgroundTransparency = 1
    status.Text = "Aimbot  ON   •   Mode  HOLD"
    status.TextColor3 = Color3.fromRGB(160, 170, 190)
    status.TextSize = 12
    status.Font = Enum.Font.GothamMedium
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = Main

    -- Divider helper
    local function divider(y)
        local d = Instance.new("Frame")
        d.Size = UDim2.new(1, -32, 0, 1)
        d.Position = UDim2.new(0, 16, 0, y)
        d.BackgroundColor3 = Color3.fromRGB(30, 32, 40)
        d.BorderSizePixel = 0
        d.Parent = Main
    end

    local function section(text, y)
        local s = Instance.new("TextLabel")
        s.Size = UDim2.new(1, -32, 0, 16)
        s.Position = UDim2.new(0, 16, 0, y)
        s.BackgroundTransparency = 1
        s.Text = text
        s.TextColor3 = Color3.fromRGB(0, 180, 255)
        s.TextSize = 11
        s.Font = Enum.Font.GothamBold
        s.TextXAlignment = Enum.TextXAlignment.Left
        s.Parent = Main
    end

    local function makeToggle(name, y, default, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -32, 0, 28)
        btn.Position = UDim2.new(0, 16, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
        btn.BorderSizePixel = 0
        btn.Text = ""
        btn.AutoButtonColor = false
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -50, 1, 0)
        label.Position = UDim2.new(0, 12, 0, 0)
        label.BackgroundTransparency = 1
        label.Text = name
        label.TextColor3 = Color3.fromRGB(220, 225, 235)
        label.TextSize = 13
        label.Font = Enum.Font.Gotham
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = btn

        -- glow indicator
        local ind = Instance.new("Frame")
        ind.Size = UDim2.new(0, 8, 0, 8)
        ind.Position = UDim2.new(1, -22, 0.5, -4)
        ind.BackgroundColor3 = default and Color3.fromRGB(0, 210, 255) or Color3.fromRGB(50, 55, 65)
        ind.BorderSizePixel = 0
        ind.Parent = btn
        local indC = Instance.new("UICorner")
        indC.CornerRadius = UDim.new(1, 0)
        indC.Parent = ind

        local state = default
        btn.MouseButton1Click:Connect(function()
            state = not state
            TweenService:Create(ind, TweenInfo.new(0.18), {
                BackgroundColor3 = state and Color3.fromRGB(0, 210, 255) or Color3.fromRGB(50, 55, 65)
            }):Play()
            TweenService:Create(btn, TweenInfo.new(0.18), {
                BackgroundColor3 = state and Color3.fromRGB(18, 40, 55) or Color3.fromRGB(22, 24, 30)
            }):Play()
            cb(state)
        end)

        if default then
            btn.BackgroundColor3 = Color3.fromRGB(18, 40, 55)
        end
    end

    local function makeButton(name, y, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -32, 0, 28)
        btn.Position = UDim2.new(0, 16, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
        btn.BorderSizePixel = 0
        btn.Text = name
        btn.TextColor3 = Color3.fromRGB(220, 225, 235)
        btn.TextSize = 13
        btn.Font = Enum.Font.Gotham
        btn.AutoButtonColor = false
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 6)
        c.Parent = btn

        btn.MouseButton1Click:Connect(cb)
        btn.MouseEnter:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(30, 35, 45)}):Play()
        end)
        btn.MouseLeave:Connect(function()
            TweenService:Create(btn, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(22, 24, 30)}):Play()
        end)
    end

    -- Layout
    section("VISUALS", 84)
    makeToggle("ESP Master", 104, true, function(v) Settings.ESPEnabled = v end)
    makeToggle("Box ESP", 136, true, function(v) Settings.BoxESP = v end)
    makeToggle("Name Tags", 168, true, function(v) Settings.NameESP = v end)
    makeToggle("Health Bar", 200, true, function(v) Settings.HealthESP = v end)
    makeToggle("Armor + Weapon", 232, true, function(v) Settings.ArmorESP = v Settings.GunESP = v end)
    makeToggle("Tracers", 264, false, function(v) Settings.TracerESP = v end)

    divider(298)
    section("COMBAT", 308)
    makeToggle("Aimbot", 328, true, function(v) Settings.AimbotEnabled = v end)
    makeToggle("Instant Lock", 360, true, function(v) Settings.InstantLock = v end)
    makeToggle("No Recoil", 392, true, function(v) Settings.NoRecoil = v end)
    makeToggle("Through Walls", 424, false, function(v) Settings.ThroughWalls = v end)
    makeToggle("Team Check", 456, true, function(v) Settings.TeamCheck = v end)

    makeButton("  CYCLE AIM MODE", 492, function()
        Settings.AimMode = Settings.AimMode % 3 + 1
        LockedTarget = nil
        status.Text = "Aimbot  " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "   •   Mode  " .. ModeNames[Settings.AimMode]
    end)

    -- Footer
    local foot = Instance.new("TextLabel")
    foot.Size = UDim2.new(1, -32, 0, 16)
    foot.Position = UDim2.new(0, 16, 1, -28)
    foot.BackgroundTransparency = 1
    foot.Text = "Right Shift  •  Toggle Menu"
    foot.TextColor3 = Color3.fromRGB(80, 85, 100)
    foot.TextSize = 11
    foot.Font = Enum.Font.Gotham
    foot.Parent = Main

    -- subtle open animation
    Main.BackgroundTransparency = 1
    for _, child in ipairs(Main:GetDescendants()) do
        if child:IsA("TextLabel") or child:IsA("TextButton") then
            child.TextTransparency = 1
        end
    end
    TweenService:Create(Main, TweenInfo.new(0.35, Enum.EasingStyle.Quint), {BackgroundTransparency = 0}):Play()
    task.delay(0.1, function()
        for _, child in ipairs(Main:GetDescendants()) do
            if child:IsA("TextLabel") or child:IsA("TextButton") then
                TweenService:Create(child, TweenInfo.new(0.3), {TextTransparency = 0}):Play()
            end
        end
    end)

    -- slow accent pulse
    task.spawn(function()
        while Main.Parent do
            TweenService:Create(glow, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.15}):Play()
            task.wait(1.8)
            TweenService:Create(glow, TweenInfo.new(1.8, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Transparency = 0.45}):Play()
            task.wait(1.8)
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
        local step = 16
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

    if Settings.AimMode == 1 and input.UserInputType == Settings.AimKey then
        Holding = true
    end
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
Players.PlayerAdded:Connect(function(p) task.wait(0.6) CreateESP(p) end)
Players.PlayerRemoving:Connect(RemoveESP)

RunService.RenderStepped:Connect(function()
    pcall(UpdateESP)
    pcall(Aimbot)
    pcall(NoRecoil)
    if StatusLabel then
        StatusLabel.Text = "Aimbot  " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "   •   Mode  " .. ModeNames[Settings.AimMode]
    end
end)

print("[FUST ELITE] loaded")
