-- dolp // esp
return function(Core)
    local ESP = {}

    function ESP.draw(plr, hum, root, head, ally, cam, dt, drawn)
        local E = Core.Settings.ESP
        if not E.Enabled or (E.TeamCheck and ally) then return end

        local x, y, w, h = Core.boxFor(cam, head, root)
        if not x then return end
        local dist = (cam.CFrame.Position - root.Position).Magnitude
        if dist > E.MaxDistance then return end

        local p = hum.MaxHealth > 0 and math.clamp(hum.Health / hum.MaxHealth, 0, 1) or 0
        local s = Core.st[plr]
        if not s then
            s = { x = x, y = y, w = w, h = h, p = p }
            Core.st[plr] = s
        else
            local a = Core.espAlpha(dt)
            s.x = Core.lerpN(s.x, x, a)
            s.y = Core.lerpN(s.y, y, a)
            s.w = Core.lerpN(s.w, w, a)
            s.h = Core.lerpN(s.h, h, a)
            s.p = Core.lerpN(s.p, p, a)
        end
        drawn[plr] = true

        local o = Core.getObjs(plr)
        o.Box.Visible = E.Box
        o.Box.Position = Vector2.new(s.x, s.y)
        o.Box.Size = Vector2.new(s.w, s.h)
        o.Box.Color = ally and E.AllyColor or E.EnemyColor

        o.HPBack.Visible = E.Health
        o.HP.Visible = E.Health
        if E.Health then
            o.HPBack.Position = Vector2.new(s.x - 5, s.y - 1)
            o.HPBack.Size = Vector2.new(3, s.h + 2)
            o.HP.Position = Vector2.new(s.x - 5, s.y + s.h * (1 - s.p))
            o.HP.Size = Vector2.new(3, s.h * s.p)
            o.HP.Color = Color3.new(1 - s.p, s.p, 0)
        end

        o.Name.Visible = E.Name
        if E.Name then
            o.Name.Text = E.NameMode == "Name" and plr.Name or plr.DisplayName
            o.Name.Position = Vector2.new(s.x + s.w / 2, s.y - 16)
        end
    end

    -- hides objects and clears lerp state for players not drawn this frame
    function ESP.finish(drawn)
        for plr, o in pairs(Core.cache) do
            if not drawn[plr] then
                Core.hideObjs(o)
                Core.st[plr] = nil
            end
        end
    end

    return ESP
end