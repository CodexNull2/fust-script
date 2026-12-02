-- FUST SAFE (No Drawing library - for unstable executors like Xeno)
-- Uses Highlight + BillboardGui instead

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer

local Settings = {
    ESPEnabled = true,
    TeamCheck = true,
    ThroughWalls = false,
    MaxDistance = 2000,

    AimbotEnabled = true,
    AimMode = 1, -- 1 Hold | 2 Press Lock | 3 Automatic
    AimKey = Enum.UserInputType.MouseButton2,
    AimPart = "Head",
    FOV = 130,
    Smoothness = 0.28,
    InstantLock = false,
    Prediction = 0.05,
}

local ModeNames = {[1] = "HOLD", [2] = "PRESS LOCK", [3] = "AUTOMATIC"}

local ESPFolder = Instance.new("Folder")
ESPFolder.Name = "FustESP"
ESPFolder.Parent = CoreGui

local Holding = false
local LockedTarget = nil
local GuiOpen = true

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

local function GetClosest()
    local closest, best = nil, Settings.FOV
    local mouse = UserInputService:GetMouseLocation()

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and IsAlive(p) and IsEnemy(p) then
            local c = p.Character
            if not c then continue end
            local part = c:FindFirstChild(Settings.AimPart) or c:FindFirstChild("HumanoidRootPart")
            if not part then continue end

            local screen, onScreen = Camera:WorldToViewportPoint(part.Position)
            if onScreen then
                local dist = (Vector2.new(screen.X, screen.Y) - mouse).Magnitude
                if dist < best then
                    if not Settings.ThroughWalls then
                        local origin = Camera.CFrame.Position
                        local dir = part.Position - origin
                        local params = RaycastParams.new()
                        params.FilterDescendantsInstances = {LocalPlayer.Character, c}
                        params.FilterType = Enum.RaycastFilterType.Exclude
                        if workspace:Raycast(origin, dir, params) then continue end
                    end
                    closest = p
                    best = dist
                end
            end
        end
    end
    return closest
end

-- Safe ESP using Highlight + Billboard
local function CreateESP(player)
    if not player or player == LocalPlayer then return end

    local highlight = Instance.new("Highlight")
    highlight.Name = player.Name
    highlight.FillTransparency = 0.7
    highlight.OutlineTransparency = 0
    highlight.FillColor = Color3.fromRGB(255, 60, 60)
    highlight.OutlineColor = Color3.fromRGB(255, 60, 60)
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Enabled = Settings.ESPEnabled
    highlight.Parent = ESPFolder

    local billboard = Instance.new("BillboardGui")
    billboard.Name = player.Name .. "_Info"
    billboard.Size = UDim2.new(0, 200, 0, 50)
    billboard.StudsOffset = Vector3.new(0, 3.2, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = ESPFolder

    local nameLabel = Instance.new("TextLabel")
    nameLabel.Size = UDim2.new(1, 0, 0, 20)
    nameLabel.BackgroundTransparency = 1
    nameLabel.Text = player.Name
    nameLabel.TextColor3 = Color3.fromRGB(255, 80, 80)
    nameLabel.TextStrokeTransparency = 0.3
    nameLabel.TextSize = 14
    nameLabel.Font = Enum.Font.GothamBold
    nameLabel.Parent = billboard

    local infoLabel = Instance.new("TextLabel")
    infoLabel.Size = UDim2.new(1, 0, 0, 18)
    infoLabel.Position = UDim2.new(0, 0, 0, 20)
    infoLabel.BackgroundTransparency = 1
    infoLabel.Text = ""
    infoLabel.TextColor3 = Color3.fromRGB(220, 220, 220)
    infoLabel.TextStrokeTransparency = 0.4
    infoLabel.TextSize = 12
    infoLabel.Font = Enum.Font.Gotham
    infoLabel.Parent = billboard

    local connection
    connection = RunService.RenderStepped:Connect(function()
        if not player or not player.Parent then
            highlight:Destroy()
            billboard:Destroy()
            connection:Disconnect()
            return
        end

        local char = player.Character
        if not char or not Settings.ESPEnabled or not IsAlive(player) then
            highlight.Enabled = false
            billboard.Enabled = false
            return
        end

        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        local head = char:FindFirstChild("Head")

        if not hrp or not hum then
            highlight.Enabled = false
            billboard.Enabled = false
            return
        end

        local dist = (hrp.Position - Camera.CFrame.Position).Magnitude
        if dist > Settings.MaxDistance then
            highlight.Enabled = false
            billboard.Enabled = false
            return
        end

        highlight.Adornee = char
        highlight.Enabled = true

        billboard.Adornee = head or hrp
        billboard.Enabled = true

        local tool = char:FindFirstChildOfClass("Tool")
        local toolName = tool and tool.Name or ""
        local hp = math.floor(hum.Health)

        infoLabel.Text = hp .. " hp   " .. math.floor(dist) .. "m" .. (toolName ~= "" and ("   " .. toolName) or "")
    end)
end

local function Aimbot()
    if not Settings.AimbotEnabled then return end

    local should = false
    if Settings.AimMode == 1 then should = Holding end
    if Settings.AimMode == 2 then should = LockedTarget and IsAlive(LockedTarget) end
    if Settings.AimMode == 3 then should = true end
    if not should then return end

    local target = (Settings.AimMode == 2 and LockedTarget) or GetClosest()
    if not target then return end

    pcall(function()
        local char = target.Character
        if not char then return end
        local part = char:FindFirstChild(Settings.AimPart) or char:FindFirstChild("HumanoidRootPart")
        if not part then return end

        local vel = part.AssemblyLinearVelocity or Vector3.zero
        local pred = part.Position + vel * Settings.Prediction
        local screen = Camera:WorldToViewportPoint(pred)
        local mouse = UserInputService:GetMouseLocation()
        local delta = Vector2.new(screen.X - mouse.X, screen.Y - mouse.Y)

        local mult = Settings.InstantLock and 0.85 or Settings.Smoothness
        mousemoverel(delta.X * mult, delta.Y * mult)
    end)
end

-- Simple GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "FustSafe"
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = gethui and gethui() or CoreGui

local Main = Instance.new("Frame")
Main.Size = UDim2.new(0, 260, 0, 320)
Main.Position = UDim2.new(0, 40, 0, 100)
Main.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
Main.BorderSizePixel = 0
Main.Parent = ScreenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = Main

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
title.BorderSizePixel = 0
title.Text = "  FUST SAFE"
title.TextColor3 = Color3.fromRGB(0, 190, 255)
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = Main

local status = Instance.new("TextLabel")
status.Size = UDim2.new(1, -12, 0, 18)
status.Position = UDim2.new(0, 8, 0, 34)
status.BackgroundTransparency = 1
status.Text = "Aimbot ON  •  HOLD"
status.TextColor3 = Color3.fromRGB(180, 180, 190)
status.TextSize = 12
status.Font = Enum.Font.Gotham
status.TextXAlignment = Enum.TextXAlignment.Left
status.Parent = Main

local function addToggle(text, y, default, callback)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 0, 26)
    btn.Position = UDim2.new(0, 8, 0, y)
    btn.BackgroundColor3 = default and Color3.fromRGB(0, 90, 140) or Color3.fromRGB(28, 28, 34)
    btn.BorderSizePixel = 0
    btn.Text = "  " .. text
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
        btn.BackgroundColor3 = state and Color3.fromRGB(0, 90, 140) or Color3.fromRGB(28, 28, 34)
        callback(state)
    end)
end

addToggle("ESP", 60, true, function(v) Settings.ESPEnabled = v end)
addToggle("Team Check", 90, true, function(v) Settings.TeamCheck = v end)
addToggle("Through Walls", 120, false, function(v) Settings.ThroughWalls = v end)
addToggle("Aimbot", 150, true, function(v) Settings.AimbotEnabled = v end)
addToggle("Instant Lock", 180, false, function(v) Settings.InstantLock = v end)

local modeBtn = Instance.new("TextButton")
modeBtn.Size = UDim2.new(1, -16, 0, 26)
modeBtn.Position = UDim2.new(0, 8, 0, 220)
modeBtn.BackgroundColor3 = Color3.fromRGB(28, 28, 34)
modeBtn.BorderSizePixel = 0
modeBtn.Text = "  Cycle Aim Mode"
modeBtn.TextColor3 = Color3.fromRGB(230, 230, 230)
modeBtn.TextSize = 13
modeBtn.Font = Enum.Font.Gotham
modeBtn.TextXAlignment = Enum.TextXAlignment.Left
modeBtn.Parent = Main
local mc = Instance.new("UICorner")
mc.CornerRadius = UDim.new(0, 5)
mc.Parent = modeBtn
modeBtn.MouseButton1Click:Connect(function()
    Settings.AimMode = Settings.AimMode % 3 + 1
    LockedTarget = nil
    status.Text = "Aimbot " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "  •  " .. ModeNames[Settings.AimMode]
end)

local foot = Instance.new("TextLabel")
foot.Size = UDim2.new(1, -12, 0, 16)
foot.Position = UDim2.new(0, 8, 1, -22)
foot.BackgroundTransparency = 1
foot.Text = "Right Shift = Toggle"
foot.TextColor3 = Color3.fromRGB(100, 100, 110)
foot.TextSize = 11
foot.Font = Enum.Font.Gotham
foot.Parent = Main

-- Input
UserInputService.InputBegan:Connect(function(input, gp)
    if gp then return end
    if input.KeyCode == Enum.KeyCode.RightShift then
        GuiOpen = not GuiOpen
        Main.Visible = GuiOpen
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

-- Start
for _, p in ipairs(Players:GetPlayers()) do
    if p ~= LocalPlayer then
        task.spawn(CreateESP, p)
    end
end
Players.PlayerAdded:Connect(function(p)
    task.wait(1)
    CreateESP(p)
end)

RunService.RenderStepped:Connect(function()
    pcall(Aimbot)
    status.Text = "Aimbot " .. (Settings.AimbotEnabled and "ON" or "OFF") .. "  •  " .. ModeNames[Settings.AimMode]
end)

print("[FUST SAFE] loaded - no Drawing library")
