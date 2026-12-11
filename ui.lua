-- dolp // ui
return function(Core)
    local UI = {}
    local S, Settings, LP, UIS = Core.S, Core.Settings, Core.LP, Core.UIS
    local BG, PANEL, FIELD, TEXT, DIM = Core.BG, Core.PANEL, Core.FIELD, Core.TEXT, Core.DIM
    local mk, round, accent, cycleVal = Core.mk, Core.round, Core.accent, Core.cycleVal

    local gui = mk("ScreenGui", { Name = "DolpUI", ResetOnSpawn = false, DisplayOrder = 999 })
    local okP = pcall(function()
        gui.Parent = gethui and gethui() or game:GetService("CoreGui")
    end)
    if not okP or not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end
    UI.gui = gui

    UI.wm = mk("TextLabel", {
        Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(240, 20),
        BackgroundColor3 = BG, BackgroundTransparency = 0.2, BorderSizePixel = 0,
        TextColor3 = TEXT, Font = Enum.Font.GothamMedium, TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Left, Text = "  dolp // rivals",
    }, gui)
    round(UI.wm, 5)

    UI.win = mk("Frame", {
        Size = UDim2.fromOffset(520, 330), Position = UDim2.fromOffset(120, 90),
        BackgroundColor3 = BG, BorderSizePixel = 0, Active = true,
    }, gui)
    round(UI.win, 8)
    UI.scale = mk("UIScale", { Scale = Settings.Menu.DPI }, UI.win)

    local side = mk("Frame", { Size = UDim2.new(0, 128, 1, 0), BackgroundColor3 = PANEL, BorderSizePixel = 0 }, UI.win)
    round(side, 8)

    UI.logo = mk("TextLabel", {
        Size = UDim2.new(1, -16, 0, 40), Position = UDim2.fromOffset(12, 6),
        BackgroundTransparency = 1, RichText = true, Font = Enum.Font.GothamBold,
        TextSize = 18, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, Text = "dolp",
    }, side)

    local dragging, dragStart, startPos
    UI.logo.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then
            dragging, dragStart, startPos = true, i.Position, UI.win.Position
        end
    end)
    table.insert(Core.conns, UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
    end))
    table.insert(Core.conns, UIS.InputChanged:Connect(function(i)
        if dragging and i.UserInputType == Enum.UserInputType.MouseMovement then
            local d = i.Position - dragStart
            UI.win.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
        end
    end))

    UI.content = mk("Frame", {
        Position = UDim2.fromOffset(140, 10), Size = UDim2.new(1, -150, 1, -20),
        BackgroundTransparency = 1,
    }, UI.win)

    UI.refreshers = {}
    local ord = 0
    local function nextOrd() ord += 1; return ord end
    UI.nextOrd = nextOrd

    local function row(body, label, valueFn, onClick)
        local b = mk("TextButton", {
            Size = UDim2.new(1, -6, 0, 24), BackgroundColor3 = FIELD, BorderSizePixel = 0,
            AutoButtonColor = false, Text = "", LayoutOrder = nextOrd(),
        }, body)
        round(b, 5)
        mk("TextLabel", {
            Size = UDim2.new(1, -12, 1, 0), Position = UDim2.fromOffset(8, 0), BackgroundTransparency = 1,
            Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TEXT,
            TextXAlignment = Enum.TextXAlignment.Left, Text = label,
        }, b)
        local v = mk("TextLabel", {
            Size = UDim2.new(1, -12, 1, 0), BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium, TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right, Text = "",
        }, b)
        local function refresh()
            local txt, col = valueFn()
            v.Text = txt
            v.TextColor3 = col or DIM
        end
        b.MouseButton1Click:Connect(function()
            if S.dead then return end
            onClick()
            UI.refreshAll()
        end)
        table.insert(UI.refreshers, refresh)
        refresh()
        return b
    end

    local function toggle(body, label, tbl, key)
        row(body, label, function()
            local on = tbl[key]
            return on and "on" or "off", on and accent() or DIM
        end, function()
            tbl[key] = not tbl[key]
        end)
    end

    local function cycle(body, label, tbl, key, list, fmt)
        row(body, label, function()
            local v = tbl[key]
            return fmt and fmt(v) or tostring(v), TEXT
        end, function()
            tbl[key] = cycleVal(list, tbl[key])
        end)
    end

    local function bind(body, label, tbl, key)
        row(body, label, function()
            if S.waiting and S.waiting.tbl == tbl and S.waiting.key == key then
                return "press key / mouse", accent()
            end
            return tbl[key].Name, TEXT
        end, function()
            S.waiting = { tbl = tbl, key = key }
        end)
    end

    local function listPage()
        local p = mk("ScrollingFrame", {
            Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
            ScrollBarThickness = 2, AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.new(), Visible = false,
        }, UI.content)
        mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, p)
        return p
    end

    local function card(parent, title, pos, size)
        local f = mk("Frame", { Position = pos, Size = size, BackgroundColor3 = PANEL, BorderSizePixel = 0 }, parent)
        round(f, 8)
        mk("TextLabel", {
            Size = UDim2.new(1, -16, 0, 24), Position = UDim2.fromOffset(10, 6), BackgroundTransparency = 1,
            Font = Enum.Font.GothamMedium, TextSize = 13, TextColor3 = TEXT,
            TextXAlignment = Enum.TextXAlignment.Left, Text = title,
        }, f)
        local body = mk("ScrollingFrame", {
            Position = UDim2.fromOffset(6, 34), Size = UDim2.new(1, -12, 1, -40),
            BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
            AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(),
        }, f)
        mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, body)
        return body
    end

    UI.toggle, UI.cycle, UI.bind, UI.card = toggle, cycle, bind, card

    UI.pages = {}
    UI.tabBtns = {}
    UI.currentTab = "combat"

    UI.pages.combat = listPage()
    UI.pages.visuals = listPage()
    UI.pages.configs = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false }, UI.content)

    -- combat
    do
        local p = UI.pages.combat
        toggle(p, "aim enabled", Settings.Aim, "Enabled")
        bind(p, "aim key", Settings.Aim, "Key")
        cycle(p, "mode", Settings.Aim, "Mode", { "Hold", "Toggle" })
        cycle(p, "method", Settings.Aim, "Method", { "camera", "mouse" })
        cycle(p, "target", Settings.Aim, "TargetPart", { "Head", "HumanoidRootPart" })
        cycle(p, "fov", Settings.Aim, "FOV", Core.FOVS)
        cycle(p, "smooth", Settings.Aim, "Smoothness", Core.SMOOTHS)
        cycle(p, "y offset", Settings.Aim, "YOffset", Core.OFFSETS)
        toggle(p, "show fov", Settings.Aim, "ShowFOV")
        toggle(p, "team check", Settings.Aim, "TeamCheck")
        toggle(p, "vis check", Settings.Aim, "VisCheck")
    end

    -- visuals
    do
        local p = UI.pages.visuals
        toggle(p, "esp enabled", Settings.ESP, "Enabled")
        toggle(p, "box", Settings.ESP, "Box")
        toggle(p, "health bar", Settings.ESP, "Health")
        toggle(p, "names", Settings.ESP, "Name")
        cycle(p, "name mode", Settings.ESP, "NameMode", { "DisplayName", "Name" })
        toggle(p, "team check", Settings.ESP, "TeamCheck")
        cycle(p, "max distance", Settings.ESP, "MaxDistance", Core.DISTS)
        cycle(p, "esp smooth", Settings.ESP, "Smooth", Core.ESP_SMOOTHS)
    end

    -- tabs
    local TABS = { "combat", "visuals", "configs" }
    local function setTab(name)
        UI.currentTab = name
        for n, p in pairs(UI.pages) do p.Visible = (n == name) end
        UI.refreshAll()
    end
    UI.setTab = setTab

    for i, name in ipairs(TABS) do
        local b = mk("TextButton", {
            Size = UDim2.new(1, -16, 0, 30), Position = UDim2.fromOffset(8, 52 + (i - 1) * 34),
            BackgroundColor3 = PANEL, BorderSizePixel = 0, AutoButtonColor = false,
            Text = name, Font = Enum.Font.GothamMedium, TextSize = 13,
            TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left,
        }, side)
        mk("UIPadding", { PaddingLeft = UDim.new(0, 12) }, b)
        round(b, 6)
        b.MouseButton1Click:Connect(function() setTab(name) end)
        UI.tabBtns[name] = b
    end
    UI.pages.combat.Visible = true

    function UI.refreshAll()
        for _, f in ipairs(UI.refreshers) do f() end
        for name, b in pairs(UI.tabBtns) do
            local on = name == UI.currentTab
            b.BackgroundColor3 = on and accent() or PANEL
            b.TextColor3 = on and BG or DIM
        end
        UI.logo.Text = ('dolp<font color="#%s"> //</font> rivals'):format(accent():ToHex())
        UI.scale.Scale = Settings.Menu.DPI
        UI.wm.Visible = Settings.Menu.Watermark
    end
    UI.refreshAll()

    return UI
end