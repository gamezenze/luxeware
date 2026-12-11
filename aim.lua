-- dolp // aim
return function(Core)
    local Aim = {}

    function Aim.collect(cam, plr, char, head, root, ally, mouse, aimOn, cands)
        local A = Core.Settings.Aim
        if not aimOn or (A.TeamCheck and ally) then return end
        local part = A.TargetPart == "Head" and head or root
        local sp, on = cam:WorldToViewportPoint(part.Position)
        if not on then return end
        local spV = Vector2.new(sp.X, sp.Y + A.YOffset)
        local d = (spV - mouse).Magnitude
        if d <= A.FOV and (not A.VisCheck or Core.visible(cam, part, char)) then
            cands[plr] = { part = part, sp = spV, d = d }
        end
    end

    -- keeps one locked target until it dies, leaves fov, or the key is released
    function Aim.apply(cam, dt, mouse, aimOn, cands)
        local S = Core.S
        local tgt
        if aimOn then
            local cur = S.lockPlr and cands[S.lockPlr]
            if cur then
                tgt = cur
            else
                S.lockPlr = nil
                local bestD
                for plr, c in pairs(cands) do
                    if not bestD or c.d < bestD then
                        bestD = c.d
                        S.lockPlr = plr
                        tgt = c
                    end
                end
            end
        else
            S.lockPlr = nil
        end
        if not tgt then return end

        local A = Core.Settings.Aim
        local a = Core.aimAlpha(dt)
        if A.Method == "mouse" and mousemoverel then
            mousemoverel((tgt.sp.X - mouse.X) * a, (tgt.sp.Y - mouse.Y) * a)
        else
            local goal = CFrame.lookAt(cam.CFrame.Position, tgt.part.Position)
            cam.CFrame = cam.CFrame:Lerp(goal, a)
        end
    end

    return Aim
end