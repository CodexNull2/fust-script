-- FUST STABLE (Crash-resistant version for Xeno)
-- Keep features, lower chance of full client crash

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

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
    MaxDistance = 2000,

    AimbotEnabled = true,
    AimMode = 1,
    AimKey = Enum.UserInputType.MouseButton2,
    AimPart = "Head",
    FOV = 120,
    Smoothness = 0.25,
    InstantLock = false,          -- turned off by default for stability
    Prediction = 0.05,
    NoRecoil = false,             -- turned off by default for stability
    ShowFOV = true,
}

local ModeNames = {[1] = "HOLD", [2] = "PRESS LOCK", [3] = "AUTOMATIC"}

local Drawings = {}
local Holding = false
local LockedTarget = nil
local GuiOpen = true
local FrameCount = 0
local TestDummy = nil

local function SafeDrawing(class)
    local ok, obj = pcall(Drawing.new, class)
    return ok and obj or nil
end

local FOVCircle = SafeDrawing("Circle")
if FOVCircle then
    FOVCircle.Thickness = 1
    FOVCircle.NumSides = 48
    FOVCircle.Radius = Settings.FOV
    FOVCircle.Filled = false
    FOVCircle.Visible = false
    FOVCircle.Color = Color3.fromRGB(0, 200, 255)
    FOVCircle.Transparency = 0.6
end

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
    local ok, s, on = pcall(function()
        return Camera:WorldToViewportPoint(pos)
    end)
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
        if a and (a:IsA("NumberValue") or a:IsA("IntValue")) then
            return math.floor(a.Value)
        end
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

local function CreateESP(p)
    if Drawings[p] then return end
    local box = SafeDrawing("Square")
    local name = SafeDrawing("Text")
    local info = SafeDrawing("Text")
    local hp = SafeDrawing("Line")

    if not (box and name and info and hp) then return end

    box.Thickness = 1
    box.Filled = false
    box.Visible = false

    name.Size = 14
    name.Center = true
    name.Outline = true
    name.Visible = false

    info.Size = 12
    info.Center = true
    info.Outline = true
    info.Visible = false

    hp.Thickness = 2
    hp.Visible = false

    Drawings[p] = {Box = box, Name = name, Info = info, Health = hp}
end

local function RemoveESP(p)
    local d = Drawings[p]
    if not d then return end
    for _, o in pairs(d) do
        pcall(function() if o then o:Remove() end end)
    end
    Drawings[p] = nil
end

local function UpdateESP()
    for p, d in pairs(Drawings) do
        pcall(function()
            if not IsAlive(p) or not Settings.ESPEnabled then
                d.Box.Visible = false
                d.Name.Visible = false
                d.Info.Visible = false
                d.Health.Visible = false
                return
            end

            local c = p.Character
            local hrp = c and c:FindFirstChild("HumanoidRootPart")
            local hum = c and c:FindFirstChildOfClass("Humanoid")
            if not hrp or not hum then
                d.Box.Visible = false
                return
            end

            local pos, on, depth = W2S(hrp.Position)
            if not on or depth > Settings.MaxDistance then
                d.Box.Visible = false
                d.Name.Visible = false
                d.Info.Visible = false
                d.Health.Visible = false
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
                d.Box.Color = col
                d.Box.Visible = true
            else
                d.Box.Visible = false
            end

            if Settings.NameESP then
                d.Name.Text = p.Name
                d.Name.Position = Vector2.new(pos.X, headPos.Y - 16)
                d.Name.Color = col
                d.Name.Visible = true
            else
                d.Name.Visible = false
            end

            local lines = {}
            if Settings.DistanceESP then
                table.insert(lines, math.floor((hrp.Position - Camera.CFrame.Position).Magnitude) .. "m")
            end
            if Settings.ArmorESP then
                local a = GetArmor(p)
                if a > 0 then table.insert(lines, "AR " .. a) end
            end
            if Settings.GunESP then
                local g = GetTool(p)
                if g ~= "None" then table.insert(lines, g) end
            end

            if #lines > 0 then
                d.Info.Text = table.concat(lines, " | ")
                d.Info.Position = Vector2.new(pos.X, footPos.Y + 3)
                d.Info.Color = col
                d.Info.Visible = true
            else
                d.Info.Visible = false
            end

            if Settings.HealthESP then
                local pct = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
                local bar = height * pct
                d.Health.From = Vector2.new(pos.X - width/2 - 5, headPos.Y + height)
                d.Health.To = Vector2.new(pos.X - width/2 - 5, headPos.Y + height - bar)
                d.Health.Color = Color3.fromRGB(255*(1-pct), 255*pct, 50)
                d.Health.Visible = true
            else
                d.Health.Visible = false
            end
        end)
    end
end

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

    if Settings.ShowFOV and FOVCircle then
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

        local mult = Settings.InstantLock and 0.9 or Settings.Smoothness
        mousemoverel(delta.X * mult, delta.Y * mult)
    end)
end

local function NoRecoil()
    if not Settings.NoRecoil then return end
    pcall(function()
        local c = LocalPlayer.Character
        if not c or not c:FindFirstChildOfClass("Tool") then return end
        local cur = Camera.CFrame
        local look = cur.LookVector
        local flat = Vector3.new(look.X, math.clamp(look.Y, -0.75, 0.75), look.Z).Unit
        Camera.CFrame = cur:Lerp(CFrame.new(cur.Position, cur.Position + flat), 0.25)
    end)
end

-- Simple GUI (lighter)
local function CreateGUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "FustStable"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.IgnoreGuiInset = true
    gui.DisplayOrder = 100

    pcall(function()
        if gethui then
            gui.Parent = gethui()
        else
            gui.Parent = CoreGui
        end
    end)
    if not gui.Parent then
        gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
    end

    local Main = Instance.new("Frame")
    Main.Size = UDim2.new(0, 280, 0, 420)
    Main.Position = UDim2.new(0, 40, 0, 90)
    Main.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    Main.BorderSizePixel = 0
    Main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 8)
    corner.Parent = Main

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 170, 255)
    stroke.Thickness = 1.2
    stroke.Parent = Main

    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 32)
    title.BackgroundColor3 = Color3.fromRGB(9, 9, 13)
    title.BorderSizePixel = 0
    title.Text = "  FUST STABLE"
    title.TextColor3 = Color3.fromRGB(0, 190, 255)
    title.TextSize = 15
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = Main

    local titleCorner = Instance.new("UICorner")
    titleCorner.CornerRadius = UDim.new(0, 8)
    titleCorner.Parent = title

    local status = Instance.new("TextLabel")
    status.Name = "Status"
    status.Size = UDim2.new(1, -16, 0, 18)
    status.Position = UDim2.new(0, 8, 0, 36)
    status.BackgroundTransparency = 1
    status.Text = "Aimbot ON  •  HOLD"
    status.TextColor3 = Color3.fromRGB(170, 170, 180)
    status.TextSize = 12
    status.Font = Enum.Font.Gotham
    status.TextXAlignment = Enum.TextXAlignment.Left
    status.Parent = Main

    local function makeToggle(name, y, default, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 26)
        btn.Position = UDim2.new(0, 8, 0, y)
        btn.BackgroundColor3 = default and Color3.fromRGB(0, 90, 140) or Color3.fromRGB(26, 26, 32)
        btn.BorderSizePixel = 0
        btn.Text = "  " .. name
        btn.TextColor3 = Color3.fromRGB(230, 230, 230)
        btn.TextSize = 13
        btn.Font = Enum.Font.Gotham
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 5)
        c.Parent = btn

        local state = default
        btn.MouseButton1Click:Connect(function()
            state = not state
            btn.BackgroundColor3 = state and Color3.fromRGB(0, 90, 140) or Color3.fromRGB(26, 26, 32)
            cb(state)
        end)
    end

    local function makeButton(name, y, cb)
        local btn = Instance.new("TextButton")
        btn.Size = UDim2.new(1, -16, 0, 26)
        btn.Position = UDim2.new(0, 8, 0, y)
        btn.BackgroundColor3 = Color3.fromRGB(26, 26, 32)
        btn.BorderSizePixel = 0
        btn.Text = "  " .. name
        btn.TextColor3 = Color3.fromRGB(230, 230, 230)
        btn.TextSize = 13
        btn.Font = Enum.Font.Gotham
        btn.TextXAlignment = Enum.TextXAlignment.Left
        btn.Parent = Main

        local c = Instance.new("UICorner")
        c.CornerRadius = UDim.new(0, 5)
        c.Parent = btn
        btn.MouseButton1Click:Connect(cb)
    end

    makeToggle("ESP Master", 60, true, function(v) Settings.ESPEnabled = v end)
    makeToggle("Box", 90, true, function(v) Settings.BoxESP = v end)
    makeToggle("Name", 120, true, function(v) Settings.NameESP = v end)
    makeToggle("Health", 150, true, function(v) Settings.HealthESP = v end)
    makeToggle("Armor + Gun", 180, true, function(v) Settings.ArmorESP = v Settings.GunESP = v end)
    makeToggle("Team Check", 210, true, function(v) Settings.TeamCheck = v end)
    makeToggle("Through Walls", 240, false, function(v) Settings.ThroughWalls = v end)
    makeToggle("Aimbot", 270, true, function(v) Settings.AimbotEnabled = v end)
    makeToggle("Instant Lock", 300, false, function(v) Settings.InstantLock = v end)
    makeToggle("No Recoil", 330, false, function(v) Settings.NoRecoil = v end)

    makeButton("Cycle Aim Mode", 365, function()
        Settings.AimMode = Settings.AimMode % 3 + 1
        LockedTarget = nil
    end)

    local foot = Instance.new("TextLabel")
    foot.Size = UDim2.new(1, -16, 0, 16)
    foot.Position = UDim2.new(0, 8, 1, -22)
    foot.BackgroundTransparency = 1
    foot.Text = "Right Shift = Toggle UI"
    foot.TextColor3 = Color3.fromRGB(100, 100, 110)
    foot.TextSize = 11
    foot.Font = Enum.Font.Gotham
    foot.Parent = Main

    return Main, status
end

local MainFrame, StatusLabel = CreateGUI()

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
        if LockedTarget then
            LockedTarget = nil
        else
            LockedTarget = GetClosest()
        end
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType == Settings.AimKey then
        Holding = false
    end
end)

for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then
        task.spawn(CreateESP, p)
    end
end
Players.PlayerAdded:Connect(function(p)
    task.wait(0.8)
    CreateESP(p)
end)
Players.PlayerRemoving:Connect(RemoveESP)

-- Throttled loop (every 2 frames for ESP)
RunService.RenderStepped:Connect(function()
    FrameCount = FrameCount + 1

    if FrameCount % 2 == 0 then
        pcall(UpdateESP)
    end

    pcall(Aimbot)
    pcall(NoRecoil)

    if StatusLabel then
        StatusLabel.Text = "Aimbot " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "  •  " .. ModeNames[Settings.AimMode]
    end
end)

print("[FUST STABLE] loaded - Instant Lock & No Recoil are OFF by default for safety")
print("Turn them on only after you confirm it doesn't crash")
