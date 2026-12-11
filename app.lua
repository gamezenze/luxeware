-- dolp // app: loop, input, unload
return function(Core, ESP, Aim, UI)
    local S, Settings = Core.S, Core.Settings
    local Players, RunService, UIS, LP = Core.Players, Core.RunService, Core.UIS, Core.LP

    local fovC = Drawing.new("Circle")
    fovC.NumSides = 64
    fovC.Filled = false
    fovC.Thickness = 1
    fovC.Visible = false

    local Unload

    table.insert(Core.conns, UIS.InputBegan:Connect(function(input, gp)
        if S.dead then return end
        if S.waiting then
            local ut = input.UserInputType
            if ut == Enum.UserInputType.Keyboard then
                if input.KeyCode ~= Enum.KeyCode.Escape then S.waiting.tbl[S.waiting.key] = input.KeyCode end
            elseif ut.Name:match("MouseButton") then
                S.waiting.tbl[S.waiting.key] = ut
            else
                return
            end
            S.waiting = nil
            S.holding, S.toggled = false, false
            UI.refreshAll()
            return
        end

        if Core.keyMatch(input, Settings.Menu.Key) then
            UI.win.Visible = not UI.win.Visible
            return
        end
        if Core.keyMatch(input, Settings.Aim.Key) then
            if Settings.Aim.Mode == "Toggle" then S.toggled = not S.toggled else S.holding = true end
            return
        end
        if not gp and input.KeyCode == Enum.KeyCode.End then Unload() end
    end))

    table.insert(Core.conns, UIS.InputEnded:Connect(function(input)
        if Core.keyMatch(input, Settings.Aim.Key) and Settings.Aim.Mode == "Hold" then
            S.holding = false
        end
    end))

    table.insert(Core.conns, LP.CharacterAdded:Connect(function()
        S.holding, S.toggled = false, false
        S.lockPlr = nil
        for k in pairs(Core.st) do Core.st[k] = nil end
    end))

    table.insert(Core.conns, Players.PlayerRemoving:Connect(Core.removeObjs))

    local fpsN, fpsT, fpsV = 0, os.clock(), 0

    local function step(dt)
        if S.dead then return end
        local cam = workspace.CurrentCamera
        if not cam then return end
        dt = math.min(dt or 1 / 60, 0.1)

        fpsN += 1
        local now = os.clock()
        if now - fpsT >= 1 then
            fpsV = fpsN
            fpsN = 0
            fpsT = now
            UI.wm.Text = ("  dolp // rivals  |  %d fps"):format(fpsV)
        end

        local mouse = UIS:GetMouseLocation()
        local A = Settings.Aim
        local aimOn = A.Enabled and ((A.Mode == "Hold" and S.holding) or (A.Mode == "Toggle" and S.toggled))

        fovC.Visible = A.Enabled and A.ShowFOV
        fovC.Position = mouse
        fovC.Radius = A.FOV

        local drawn, cands = {}, {}

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr == LP then continue end
            local ok, err = pcall(function()
                local char, hum, root, head = Core.getData(plr)
                if not char then return end
                local ally = Core.sameTeam(plr)
                ESP.draw(plr, hum, root, head, ally, cam, dt, drawn)
                Aim.collect(cam, plr, char, head, root, ally, mouse, aimOn, cands)
            end)
            if not ok then Core.report(err) end
        end

        ESP.finish(drawn)
        Aim.apply(cam, dt, mouse, aimOn, cands)
    end

    RunService:BindToRenderStep("dolpStep", Enum.RenderPriority.Camera.Value + 1, function(dt)
        local ok, err = pcall(step, dt)
        if not ok then Core.report(err) end
    end)

    Unload = function()
        if S.dead then return end
        S.dead = true
        pcall(function() RunService:UnbindFromRenderStep("dolpStep") end)
        for _, c in ipairs(Core.conns) do c:Disconnect() end
        for plr in pairs(Core.cache) do Core.removeObjs(plr) end
        fovC:Remove()
        UI.gui:Destroy()
        if getgenv then getgenv().DolpUnload = nil end
    end

    if getgenv then getgenv().DolpUnload = Unload end
    return Unload
end