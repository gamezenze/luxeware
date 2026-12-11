-- dolp // core
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Core = {}
Core.Players = Players
Core.RunService = RunService
Core.UIS = UIS
Core.HttpService = HttpService
Core.LP = Players.LocalPlayer

Core.ACCENTS = { Color3.fromRGB(255, 175, 165), Color3.fromRGB(120, 200, 255), Color3.fromRGB(150, 255, 160), Color3.fromRGB(200, 160, 255) }
Core.ACCENT_NAMES = { "pink", "blue", "green", "purple" }
Core.DPIS = { 0.8, 0.88, 1, 1.2 }
Core.FOVS = { 60, 90, 120, 180, 250 }
Core.SMOOTHS = { 0, 0.2, 0.35, 0.5, 0.8 }
Core.ESP_SMOOTHS = { 0, 8, 14, 22 }
Core.DISTS = { 500, 1000, 1500, 3000 }
Core.OFFSETS = { 0, 36, -36 }
Core.BG = Color3.fromRGB(17, 17, 21)
Core.PANEL = Color3.fromRGB(23, 23, 28)
Core.FIELD = Color3.fromRGB(32, 32, 38)
Core.TEXT = Color3.fromRGB(225, 225, 230)
Core.DIM = Color3.fromRGB(105, 105, 115)

Core.Settings = {
    Menu = { Key = Enum.KeyCode.Insert, Watermark = true, DPI = 0.88, Accent = 1 },
    ESP = {
        Enabled = true, Box = true, Health = true, Name = true,
        NameMode = "DisplayName", TeamCheck = true, MaxDistance = 1500,
        Smooth = 14,
        EnemyColor = Color3.fromRGB(255, 80, 80), AllyColor = Color3.fromRGB(80, 255, 120),
    },
    Aim = {
        Enabled = true, Key = Enum.UserInputType.MouseButton2, Mode = "Hold", Method = "camera",
        FOV = 120, ShowFOV = true, Smoothness = 0.35, TargetPart = "Head",
        TeamCheck = true, VisCheck = false, YOffset = 36,
    },
}

Core.cache = {}     -- drawing objects per player
Core.conns = {}     -- connections, disconnected on unload
Core.st = {}        -- esp lerp state per player
Core.S = { lockPlr = nil, holding = false, toggled = false, waiting = nil, dead = false }

Core.rp = RaycastParams.new()
Core.rp.FilterType = Enum.RaycastFilterType.Exclude
Core.rp.IgnoreWater = true

local seen = {}
function Core.report(e)
    local m = tostring(e)
    if not seen[m] then
        seen[m] = true
        warn("[dolp] " .. m)
    end
end

function Core.accent()
    return Core.ACCENTS[Core.Settings.Menu.Accent]
end

function Core.cycleVal(list, cur)
    for i, v in ipairs(list) do
        if v == cur then return list[i % #list + 1] end
    end
    return list[1]
end

function Core.lerpN(a, b, t)
    return a + (b - a) * t
end

function Core.espAlpha(dt)
    local k = Core.Settings.ESP.Smooth
    if k <= 0 then return 1 end
    return 1 - math.exp(-k * dt)
end

function Core.aimAlpha(dt)
    local s = Core.Settings.Aim.Smoothness
    if s <= 0 then return 1 end
    return 1 - math.exp(-dt / (s * 0.5))
end

function Core.mk(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props or {}) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end

function Core.round(o, r)
    Core.mk("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o)
end

function Core.newDraw(class, props)
    local d = Drawing.new(class)
    for k, v in pairs(props) do d[k] = v end
    return d
end

function Core.getObjs(plr)
    local o = Core.cache[plr]
    if o then return o end
    o = {
        Box = Core.newDraw("Square", { Thickness = 1, Filled = false, Visible = false }),
        HPBack = Core.newDraw("Square", { Filled = true, Color = Color3.new(0, 0, 0), Visible = false }),
        HP = Core.newDraw("Square", { Filled = true, Visible = false }),
        Name = Core.newDraw("Text", { Size = 13, Center = true, Outline = true, Color = Color3.new(1, 1, 1), Visible = false }),
    }
    Core.cache[plr] = o
    return o
end

function Core.hideObjs(o)
    for _, d in pairs(o) do d.Visible = false end
end

function Core.removeObjs(plr)
    local o = Core.cache[plr]
    if o then
        for _, d in pairs(o) do d:Remove() end
        Core.cache[plr] = nil
    end
    Core.st[plr] = nil
    if Core.S.lockPlr == plr then Core.S.lockPlr = nil end
end

function Core.sameTeam(plr)
    return plr.Team ~= nil and plr.Team == Core.LP.Team
end

function Core.getData(plr)
    local c = plr.Character
    if not c then return end
    local h = c:FindFirstChildOfClass("Humanoid")
    local root = c:FindFirstChild("HumanoidRootPart")
    local head = c:FindFirstChild("Head")
    if not (h and root and head) or h.Health <= 0 then return end
    return c, h, root, head
end

-- box top anchors to head, bottom to root: stops bobbing with animation
function Core.boxFor(cam, head, root)
    local top, t = cam:WorldToViewportPoint(head.Position + Vector3.new(0, 0.7, 0))
    local bot, b = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.1, 0))
    if not (t and b) then return end
    local h = bot.Y - top.Y
    if h <= 0 then return end
    local w = h * 0.55
    return top.X - w / 2, top.Y, w, h
end

function Core.visible(cam, part, char)
    local f = { char }
    if Core.LP.Character then f[#f + 1] = Core.LP.Character end
    Core.rp.FilterDescendantsInstances = f
    local origin = cam.CFrame.Position
    return workspace:Raycast(origin, part.Position - origin, Core.rp) == nil
end

function Core.keyMatch(input, key)
    return input.KeyCode == key or input.UserInputType == key
end

return Core