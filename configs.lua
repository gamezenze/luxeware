-- dolp // configs
return function(Core, UI)
    local Cfg = {}
    local S, Settings, HttpService = Core.S, Core.Settings, Core.HttpService
    local mk, round, accent = Core.mk, Core.round, Core.accent
    local TEXT, DIM, FIELD = Core.TEXT, Core.DIM, Core.FIELD

    local AUTO = "dolp_autoload.txt"
    local statusLbl, nameBox, listBox
    local function setStatus(t) if statusLbl then statusLbl.Text = t end end

    local left = UI.card(UI.pages.configs, "configs", UDim2.fromOffset(0, 0), UDim2.new(0.5, -4, 1, 0))
    local right = UI.card(UI.pages.configs, "general", UDim2.new(0.5, 4, 0, 0), UDim2.new(0.5, -4, 1, 0))

    nameBox = mk("TextBox", {
        Size = UDim2.new(1, -6, 0, 24), BackgroundColor3 = FIELD, BorderSizePixel = 0,
        Font = Enum.Font.Gotham, TextSize = 12, TextColor3 = TEXT, PlaceholderText = "config name",
        Text = "default", ClearTextOnFocus = false, LayoutOrder = UI.nextOrd(),
    }, left)
    round(nameBox, 5)

    local bf = mk("Frame", { Size = UDim2.new(1, -6, 0, 76), BackgroundTransparency = 1, LayoutOrder = UI.nextOrd() }, left)
    mk("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 24), CellPadding = UDim2.fromOffset(4, 4) }, bf)

    local canFile = writefile ~= nil and readfile ~= nil and isfile ~= nil and listfiles ~= nil

    local function pathOf(n)
        local clean = n:gsub("[^%w_%-]", "")
        return "dolp_" .. clean .. ".json"
    end

    local function serialize()
        local out = {}
        for _, sec in ipairs({ "ESP", "Aim", "Menu" }) do
            out[sec] = {}
            for k, v in pairs(Settings[sec]) do
                local t = type(v)
                if t == "number" or t == "string" or t == "boolean" then out[sec][k] = v end
            end
        end
        out.Menu.Key = tostring(Settings.Menu.Key)
        out.Aim.Key = tostring(Settings.Aim.Key)
        return out
    end

    local function parseEnum(s)
        if type(s) ~= "string" then return nil end
        local kind, name = s:match("^Enum%.(%w+)%.(%w+)$")
        if not kind then return nil end
        local ok, e = pcall(function() return Enum[kind][name] end)
        return ok and e or nil
    end

    local function apply(data)
        for _, sec in ipairs({ "ESP", "Aim", "Menu" }) do
            if type(data[sec]) == "table" then
                for k, v in pairs(data[sec]) do
                    local cur = Settings[sec][k]
                    if cur ~= nil and type(v) == type(cur) then Settings[sec][k] = v end
                end
            end
        end
        Settings.Menu.Key = parseEnum(data.Menu and data.Menu.Key) or Settings.Menu.Key
        Settings.Aim.Key = parseEnum(data.Aim and data.Aim.Key) or Settings.Aim.Key
        S.holding, S.toggled = false, false
    end

    local function loadByName(n)
        if not canFile then return false, "executor has no file api" end
        local path = pathOf(n)
        if not isfile(path) then return false, "no " .. n end
        local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
        if not ok or type(data) ~= "table" then return false, "bad file " .. n end
        apply(data)
        return true, "loaded " .. n
    end

    local function getAutoload()
        if not canFile or not isfile(AUTO) then return nil end
        local ok, s = pcall(readfile, AUTO)
        if ok and s and s ~= "" then return s end
        return nil
    end

    local function setAutoload(n)
        if canFile then writefile(AUTO, n or "") end
    end

    local function listConfigs()
        local names = {}
        if listfiles then
            local ok, files = pcall(listfiles, "")
            if ok and files then
                for _, f in ipairs(files) do
                    local n = tostring(f):match("dolp_([^/\\]+)%.json$")
                    if n then table.insert(names, n) end
                end
            end
        end
        table.sort(names)
        return names
    end

    listBox = mk("Frame", {
        Size = UDim2.new(1, -6, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1, LayoutOrder = UI.nextOrd(),
    }, left)
    mk("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, listBox)

    local function rebuildList()
        for _, c in ipairs(listBox:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local auto = getAutoload()
        for _, n in ipairs(listConfigs()) do
            local b = mk("TextButton", {
                Size = UDim2.new(1, -2, 0, 22), BackgroundColor3 = FIELD, BorderSizePixel = 0,
                AutoButtonColor = false, Font = Enum.Font.Gotham, TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextColor3 = (n == nameBox.Text) and accent() or TEXT,
                Text = (auto == n and "  • " or "    ") .. n .. (auto == n and "   auto load" or ""),
                LayoutOrder = UI.nextOrd(),
            }, listBox)
            round(b, 5)
            b.MouseButton1Click:Connect(function()
                nameBox.Text = n
                setStatus("selected " .. n)
                rebuildList()
            end)
        end
    end

    local function btn(text, fn)
        local b = mk("TextButton", {
            BackgroundColor3 = FIELD, BorderSizePixel = 0, AutoButtonColor = false,
            Font = Enum.Font.GothamMedium, TextSize = 12, TextColor3 = TEXT, Text = text,
        }, bf)
        round(b, 5)
        b.MouseButton1Click:Connect(fn)
        return b
    end

    btn("load", function()
        local ok, msg = loadByName(nameBox.Text)
        if ok then UI.refreshAll() end
        setStatus(msg)
    end).TextColor3 = accent()

    btn("save", function()
        local n = nameBox.Text
        if not canFile then return setStatus("executor has no file api") end
        if pathOf(n) == "dolp_.json" then return setStatus("name it first") end
        writefile(pathOf(n), HttpService:JSONEncode(serialize()))
        rebuildList()
        setStatus("saved " .. n)
    end)

    btn("auto load", function()
        local n = nameBox.Text
        if not canFile then return setStatus("executor has no file api") end
        if getAutoload() == n then
            setAutoload("")
            setStatus("auto load off")
        else
            setAutoload(n)
            setStatus("auto load: " .. n)
        end
        rebuildList()
    end)

    btn("refresh", function()
        rebuildList()
        setStatus("refreshed")
    end)

    statusLbl = mk("TextLabel", {
        Size = UDim2.new(1, -6, 0, 16), BackgroundTransparency = 1, LayoutOrder = UI.nextOrd(),
        Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = DIM,
        TextXAlignment = Enum.TextXAlignment.Left, Text = canFile and "ready" or "no file api, configs off",
    }, left)

    rebuildList()

    -- general
    UI.bind(right, "menu key", Settings.Menu, "Key")
    UI.toggle(right, "watermark", Settings.Menu, "Watermark")
    UI.cycle(right, "dpi scale", Settings.Menu, "DPI", Core.DPIS, function(v) return math.floor(v * 100 + 0.5) .. "%" end)
    UI.cycle(right, "accent color", Settings.Menu, "Accent", { 1, 2, 3, 4 }, function(v) return Core.ACCENT_NAMES[v] end)

    -- autoload at start
    if canFile then
        local auto = getAutoload()
        if auto and auto ~= "" then
            nameBox.Text = auto
            local ok, msg = loadByName(auto)
            setStatus(ok and ("auto loaded " .. auto) or msg)
            UI.refreshAll()
        end
    end

    return Cfg
end