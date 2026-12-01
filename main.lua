local P = game:GetService("Players").LocalPlayer
local UIS = game:GetService("UserInputService")
local RS = game:GetService("RunService")
local TS = game:GetService("TweenService")
local PG = P:WaitForChild("PlayerGui")
local Lighting = game:GetService("Lighting")

-- ==========================================
-- CẤU HÌNH & BIẾN TOÀN CỤC
-- ==========================================
local CFG = {
    FreezeDuration = 0.15, BasePower = 70, SlopeBonus = 1.4, HeightScale = 0.12, SpeedScale = 0.15,
    MaxPower = 250, AngleFromVertical = 45, SpeedMultiplier = 20, MaxHorizSpeed = 300,
}

local Config = {
    FarmTickets = false, FarmMode = "TP", FarmDelay = 0.2, SkyFarm = false, UnderMapFarm = false,
    SkyY = 280, UnderMapY = -120, AntiNextbot = false, AntiDistance = 28, AutoRevive = false, Noclip = false,
    FPS_RemoveTextures = false, FPS_HidePlayers = false, FPS_HideEffects = false, FPS_LowGFX = false, FPS_NoShadows = false, FPS_Fullbright = false,
}

-- ==========================================
-- HÀM DÒ TÌM FOLDER
-- ==========================================
local function findFolder(paths)
    for _, path in ipairs(paths) do
        local current = workspace
        local ok = true
        for _, name in ipairs(path) do
            current = current:FindFirstChild(name)
            if not current then ok = false break end
        end
        if ok then return current end
    end
    return nil
end

local BotFolder, TicketsFolder
local function refreshFolders()
    BotFolder = findFolder({{"Players"}, {"Game", "Players"}, {"Game", "Bots"}})
    TicketsFolder = findFolder({{"Effects", "Tickets"}, {"Game", "Effects", "Tickets"}, {"Game", "Tickets"}})
end
refreshFolders()

local function getHRP()
    local char = P.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

-- ==========================================
-- LOGIC FARM & SAFE PLATFORM
-- ==========================================
local safePlatform = nil
local isGoingToTicket = false

local function createSafePlatform(mode)
    if safePlatform then safePlatform:Destroy() end
    local y = mode == "sky" and Config.SkyY or Config.UnderMapY
    safePlatform = Instance.new("Part", workspace)
    safePlatform.Name = "MioSafePlatform"; safePlatform.Size = Vector3.new(50, 1, 50); safePlatform.Anchored = true
    safePlatform.CanCollide = true; safePlatform.Transparency = 0.5; safePlatform.Material = Enum.Material.SmoothPlastic
    safePlatform.Color = mode == "sky" and Color3.fromRGB(255, 105, 180) or Color3.fromRGB(50, 50, 50)
    
    local hrp = getHRP()
    if hrp then safePlatform.CFrame = CFrame.new(hrp.Position.X, y, hrp.Position.Z); hrp.CFrame = safePlatform.CFrame + Vector3.new(0, 3.5, 0) end
end

local function destroySafePlatform()
    if safePlatform then safePlatform:Destroy() safePlatform = nil end
end

local function getClosestTicket(hrp)
    if not TicketsFolder then return nil end
    local closest, closestDist = nil, math.huge
    for _, ticket in ipairs(TicketsFolder:GetChildren()) do
        local part = ticket:IsA("BasePart") and ticket or ticket:FindFirstChildWhichIsA("BasePart")
        if part and part.Parent then
            local dist = (hrp.Position - part.Position).Magnitude
            if dist < closestDist then closestDist = dist closest = part end
        end
    end
    return closest
end

task.spawn(function()
    while true do
        task.wait(0.1)
        if not Config.FarmTickets or isGoingToTicket then continue end
        local hrp = getHRP()
        if not hrp then continue end
        local target = getClosestTicket(hrp)
        if target then
            isGoingToTicket = true
            if Config.FarmMode == "TP" then hrp.CFrame = target.CFrame + Vector3.new(0, 2.8, 0)
            else
                local dist = (hrp.Position - target.Position).Magnitude
                local tw = TS:Create(hrp, TweenInfo.new(math.clamp(dist / 15, 0.1, 1), Enum.EasingStyle.Linear), {CFrame = target.CFrame + Vector3.new(0, 2.8, 0)})
                tw:Play() tw.Completed:Wait()
            end
            task.wait(Config.FarmDelay)
            if safePlatform and safePlatform.Parent then hrp.CFrame = safePlatform.CFrame + Vector3.new(0, 3.5, 0) end
            isGoingToTicket = false
        end
    end
end)

-- ==========================================
-- LOGIC ANTI NEXTBOT & REVIVE
-- ==========================================
task.spawn(function()
    while true do
        task.wait(0.1)
        if not Config.AntiNextbot or not BotFolder then continue end
        local hrp = getHRP()
        if not hrp then continue end
        for _, bot in ipairs(BotFolder:GetChildren()) do
            if bot:IsA("Model") and not P:FindFirstChild(bot.Name) then
                local root = bot:FindFirstChild("HumanoidRootPart") or bot:FindFirstChildWhichIsA("BasePart")
                if root and (hrp.Position - root.Position).Magnitude < Config.AntiDistance then
                    local dir = (hrp.Position - root.Position).Unit
                    hrp.CFrame = hrp.CFrame + dir * 20
                end
            end
        end
    end
end)

task.spawn(function()
    while true do
        task.wait(0.5)
        if not Config.AutoRevive then continue end
        local char = P.Character
        if not char then continue end
        for _, v in ipairs(char:GetDescendants()) do
            if v:IsA("ProximityPrompt") and (v.ActionText:lower():find("revive") or v.Name:lower():find("revive")) then
                local target = v.Parent; local hrp = getHRP()
                if hrp and target then
                    hrp.CFrame = target.CFrame * CFrame.new(0, 0, 3.5)
                    task.wait(0.1); pcall(function() v:InputHoldBegin() end)
                    task.wait(4.5); pcall(function() v:InputHoldEnd() end)
                end
            end
        end
    end
end)

-- ==========================================
-- LOGIC FPS BOOST
-- ==========================================
local function setFPSBoost()
    if Config.FPS_RemoveTextures then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("Texture") or v:IsA("Decal") then pcall(function() v.Transparency = 1 end) end
            if v:IsA("MeshPart") then pcall(function() v.TextureID = "" end) end
        end
    end
    if Config.FPS_HideEffects then
        for _, v in ipairs(workspace:GetDescendants()) do
            if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Fire") or v:IsA("Smoke") then v.Enabled = false end
        end
    end
    if Config.FPS_HidePlayers then
        for _, plr in ipairs(game.Players:GetPlayers()) do
            if plr ~= P and plr.Character then
                for _, part in ipairs(plr.Character:GetDescendants()) do
                    if part:IsA("BasePart") or part:IsA("Decal") then part.LocalTransparencyModifier = 1 end
                end
            end
        end
    end
    if Config.FPS_LowGFX then pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end) end
    if Config.FPS_NoShadows then Lighting.GlobalShadows = false end
    if Config.FPS_Fullbright then
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000; Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    end
end

-- ==========================================
-- GIAO DIỆN MIO HUB
-- ==========================================
local function startMain()
    if PG:FindFirstChild("MioHub") then PG.MioHub:Destroy() end
    local function mk(cls, props, parent) local o = Instance.new(cls); for k, v in pairs(props) do o[k] = v end; o.Parent = parent; return o end

    local C_Bg, C_Sidebar, C_Accent = Color3.fromRGB(12, 12, 12), Color3.fromRGB(18, 18, 18), Color3.fromRGB(255, 105, 180)
    local C_Text, C_SubText, C_Item = Color3.fromRGB(240, 240, 240), Color3.fromRGB(140, 140, 140), Color3.fromRGB(25, 25, 25)

    local sg = mk("ScreenGui", {Name = "MioHub", ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true}, PG)
    
    -- Nút MIO
    local floatBtn = mk("TextButton", {Size = UDim2.new(0, 70, 0, 30), Position = UDim2.new(0, 20, 0, 20), BackgroundColor3 = C_Bg, Text = "MIO", TextColor3 = C_Accent, Font = Enum.Font.GothamBlack, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 10}, sg)
    mk("UICorner", {CornerRadius = UDim.new(0.2, 0)}, floatBtn); mk("UIStroke", {Color = C_Accent, Thickness = 1.5}, floatBtn)
    
    local fbDrag, fbStart, fbPos
    floatBtn.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then fbDrag, fbStart, fbPos = true, input.Position, floatBtn.Position end end)
    floatBtn.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then fbDrag = false end end)
    UIS.InputChanged:Connect(function(input) if fbDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local d = input.Position - fbStart; floatBtn.Position = UDim2.new(fbPos.X.Scale, fbPos.X.Offset + d.X, fbPos.Y.Scale, fbPos.Y.Offset + d.Y) end end)

    local main = mk("Frame", {Size = UDim2.new(0, 500, 0, 320), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_Bg, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, sg)
    mk("UICorner", {CornerRadius = UDim.new(0.02, 0)}, main); mk("UIStroke", {Color = C_Accent, Thickness = 1.5, Transparency = 0.2}, main)
    
    local topBar = mk("Frame", {Size = UDim2.new(1, 0, 0, 35), BackgroundTransparency = 1}, main)
    local logoFrame = mk("Frame", {Size = UDim2.new(0, 100, 0, 100), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1}, topBar)
    mk("TextLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "MIO", TextColor3 = C_Accent, Font = Enum.Font.GothamBlack, TextSize = 14}, logoFrame)
    
    task.spawn(function()
        while main.Parent do
            local petal = mk("Frame", {Size = UDim2.new(0, math.random(3, 6), 0, math.random(3, 6)), BackgroundColor3 = Color3.fromRGB(255, 182, 193), BorderSizePixel = 0, Position = UDim2.new(0.5, math.random(-30, 30), 0.5, math.random(-20, 20)), BackgroundTransparency = 0, ZIndex = 5}, logoFrame)
            mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, petal)
            TS:Create(petal, TweenInfo.new(math.random(10, 20)/10, Enum.EasingStyle.Linear), {Position = UDim2.new(0.5, math.random(-40, 40), 0.5, math.random(20, 50)), BackgroundTransparency = 1, Size = UDim2.new(0, 1, 0, 1), Rotation = math.random(-180, 180)}):Play()
            task.wait(0.2); task.delay(2, function() petal:Destroy() end)
        end
    end)

    local btnClose = mk("TextButton", {Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -35, 0, 2), BackgroundTransparency = 1, Text = "X", TextColor3 = C_SubText, Font = Enum.Font.GothamBold, TextSize = 14}, topBar)

    local function toggleMenu(show)
        if show then
            local btnAbsPos, btnAbsSize = floatBtn.AbsolutePosition, floatBtn.AbsoluteSize
            local ring = mk("Frame", {Size = UDim2.new(0,0,0,0), Position = UDim2.new((btnAbsPos.X + btnAbsSize.X/2)/sg.AbsoluteSize.X, 0, (btnAbsPos.Y + btnAbsSize.Y/2)/sg.AbsoluteSize.Y, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 50}, sg)
            mk("UICorner", {CornerRadius = UDim.new(1, 0)}, ring); TS:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quart), {Size = UDim2.new(0, 1500, 0, 1500), BackgroundTransparency = 1}):Play(); task.delay(0.4, function() ring:Destroy() end)
            floatBtn.Visible = false; main.Visible = true; main.Size = UDim2.new(0, 0, 0, 0); main.Rotation = -5
            TS:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 500, 0, 320), Rotation = 0}):Play()
        else main.Visible = false; floatBtn.Visible = true end
    end

    floatBtn.MouseButton1Click:Connect(function() toggleMenu(true) end); btnClose.MouseButton1Click:Connect(function() toggleMenu(false) end)
    UIS.InputBegan:Connect(function(input, gp) if gp then return end; if input.KeyCode == Enum.KeyCode.RightShift then toggleMenu(not main.Visible) end end)
    
    local sidebar = mk("Frame", {Size = UDim2.new(0, 130, 1, -45), Position = UDim2.new(0, 10, 0, 40), BackgroundColor3 = C_Sidebar, BorderSizePixel = 0}, main)
    mk("UICorner", {CornerRadius = UDim.new(0.04, 0)}, sidebar); mk("TextLabel", {Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -25), BackgroundTransparency = 1, Text = "cre by mio", TextColor3 = C_SubText, Font = Enum.Font.GothamBold, TextSize = 12, TextTransparency = 0.4}, sidebar)
    
    local content = mk("ScrollingFrame", {Size = UDim2.new(1, -160, 1, -45), Position = UDim2.new(0, 150, 0, 40), BackgroundTransparency = 1, ScrollBarThickness = 2, ScrollBarImageColor3 = C_Accent, CanvasSize = UDim2.new(0, 0, 1, 0)}, main)
    mk("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, content)

    local tabs = {}
    local function createTab(name, order)
        local btn = mk("TextButton", {Size = UDim2.new(1, -10, 0, 35), Position = UDim2.new(0, 5, 0, 5 + (order * 40)), BackgroundColor3 = C_Item, Text = "  " .. name, TextColor3 = C_SubText, Font = Enum.Font.GothamSemibold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, AutoButtonColor = false}, sidebar)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, btn); local origPos = btn.Position; btn.Position = UDim2.new(-1, 0, origPos.Y.Scale, origPos.Y.Offset)
        TS:Create(btn, TweenInfo.new(0.4 + (order*0.1), Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = origPos}):Play()
        local page = mk("Frame", {Size = UDim2.new(1, 0, 0, 0), BackgroundTransparency = 1, Visible = false}, content); mk("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        table.insert(tabs, {btn = btn, page = page}); return page
    end

    local function switchTab(index)
        for i, tab in ipairs(tabs) do
            if i == index then TS:Create(tab.btn, TweenInfo.new(0.2), {BackgroundColor3 = C_Accent, TextColor3 = C_Bg}):Play(); tab.page.Visible = true
            else TS:Create(tab.btn, TweenInfo.new(0.2), {BackgroundColor3 = C_Item, TextColor3 = C_SubText}):Play(); tab.page.Visible = false end
        end
    end

    local tabMain, tabFarm, tabCombat, tabFPS, tabMap = createTab("Chức năng", 0), createTab("Farm Vé", 1), createTab("Chiến đấu", 2), createTab("FPS Boost", 3), createTab("Bản đồ", 4)
    switchTab(1); for i, tab in ipairs(tabs) do tab.btn.MouseButton1Click:Connect(function() switchTab(i) end) end

    local function createButton(parent, text, callback)
        local b = mk("TextButton", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C_Item, Text = text, TextColor3 = C_Text, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, LayoutOrder = #parent:GetChildren()}, parent)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, b); local stroke = mk("UIStroke", {Color = C_Accent, Thickness = 1, Transparency = 0.8}, b)
        b.MouseEnter:Connect(function() TS:Create(stroke, TweenInfo.new(0.1), {Transparency = 0}):Play(); b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) end)
        b.MouseLeave:Connect(function() TS:Create(stroke, TweenInfo.new(0.1), {Transparency = 0.8}):Play(); b.BackgroundColor3 = C_Item end)
        b.MouseButton1Click:Connect(callback); return b
    end

    local function createToggle(parent, text, default, callback)
        local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C_Item, LayoutOrder = #parent:GetChildren()}, parent)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, f); mk("TextLabel", {Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = C_Text, Font = Enum.Font.GothamSemibold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left}, f)
        local switchBg = mk("Frame", {Size = UDim2.new(0, 36, 0, 20), Position = UDim2.new(1, -46, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = default and C_Accent or Color3.fromRGB(60, 60, 60)}, f)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, switchBg); local knob = mk("Frame", {Size = UDim2.new(0, 16, 0, 16), Position = default and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = default and C_Bg or C_Accent}, switchBg)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, knob); local state = default
        local btnHit = mk("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = ""}, f)
        btnHit.MouseButton1Click:Connect(function()
            state = not state; if state then TS:Create(switchBg, TweenInfo.new(0.15), {BackgroundColor3 = C_Accent}):Play(); TS:Create(knob, TweenInfo.new(0.15), {Position = UDim2.new(1, -18, 0.5, 0), BackgroundColor3 = C_Bg}):Play()
            else TS:Create(switchBg, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(60, 60, 60)}):Play(); TS:Create(knob, TweenInfo.new(0.15), {Position = UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = C_Accent}):Play() end
            if callback then callback(state) end
        end); return f
    end

    local function createTextBox(parent, placeholder, default)
        local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C_Item, LayoutOrder = #parent:GetChildren()}, parent)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, f); local tb = mk("TextBox", {Size = UDim2.new(1, -20, 1, -10), Position = UDim2.new(0, 10, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = Color3.fromRGB(10, 10, 10), Text = default, PlaceholderText = placeholder, TextColor3 = C_Text, Font = Enum.Font.Code, TextSize = 12, ClearTextOnFocus = false}, f)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, tb); return tb
    end

    -- Kéo thả Menu
    local dragging, dragInput, dragStart, startPos
    topBar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = input.Position; startPos = main.Position; input.Changed:Connect(function() if input.UserInputState == Enum.UserInputState.End then dragging = false end end) end end)
    topBar.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
    UIS.InputChanged:Connect(function(input) if input == dragInput and dragging then local delta = input.Position - dragStart; main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y) end end)

    -- LOGIC FREEZE & BOOST
    local freezing = false
    local function hrp() local c = P.Character; local h = c and c:FindFirstChildOfClass("Humanoid"); if not h or h.Health <= 0 then return nil end; return c:FindFirstChild("HumanoidRootPart") end
    local function onSlope(r) local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Exclude; rp.FilterDescendantsInstances = {P.Character}; local hit = workspace:Raycast(r.Position, Vector3.new(0, -6, 0), rp); return hit and hit.Normal.Y < .95 and hit.Normal.Y > .1 end
    local function launch()
        local r = hrp(); if not r then return end; local v = r.AssemblyLinearVelocity; local hs = Vector3.new(v.X, 0, v.Z).Magnitude; local alt = math.max(r.Position.Y, 0); local horiz = Vector3.new(v.X, 0, v.Z); local fwd
        if horiz.Magnitude > 1.5 then fwd = horiz.Unit else local cam = workspace.CurrentCamera; local lv = (cam and cam.CFrame.LookVector) or r.CFrame.LookVector; fwd = Vector3.new(lv.X, 0, lv.Z); fwd = fwd.Magnitude < .01 and Vector3.new(0, 0, -1) or fwd.Unit end
        local ang = math.rad(CFG.AngleFromVertical); local dir = (fwd * math.sin(ang) + Vector3.new(0, 1, 0) * math.cos(ang)).Unit
        local power = CFG.BasePower + alt * CFG.HeightScale + hs * CFG.SpeedScale; if onSlope(r) then power = power * CFG.SlopeBonus end; power = math.min(power, CFG.MaxPower)
        local boostedHoriz = horiz * CFG.SpeedMultiplier; local newV = Vector3.new(boostedHoriz.X, math.max(v.Y, 0), boostedHoriz.Z) + dir * power; local fh = Vector3.new(newV.X, 0, newV.Z)
        if fh.Magnitude > CFG.MaxHorizSpeed then fh = fh.Unit * CFG.MaxHorizSpeed end; r.AssemblyLinearVelocity = Vector3.new(fh.X, newV.Y, fh.Z)
    end
    
    local function doFreeze()
        if freezing then return end; freezing = true
        local overlay = mk("Frame", {Size = UDim2.fromScale(1,1), BackgroundColor3 = Color3.new(0,0,0), BackgroundTransparency = 0.6, ZIndex = 20}, sg)
        local t2 = os.clock(); while os.clock() - t2 < CFG.FreezeDuration do end; launch(); overlay:Destroy(); freezing = false
    end

    -- Nút LAG Nổi
    local floatLagBtn = mk("TextButton", {Size = UDim2.new(0, 60, 0, 60), Position = UDim2.new(1, -80, 1, -100), BackgroundColor3 = C_Bg, Text = "LAG", TextColor3 = C_Accent, Font = Enum.Font.GothamBlack, TextSize = 14, BorderSizePixel = 0, AutoButtonColor = false, Visible = false, ZIndex = 15}, sg)
    mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, floatLagBtn); mk("UIStroke", {Color = C_Accent, Thickness = 2}, floatLagBtn)
    local flDrag, flStart, flPos
    floatLagBtn.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flDrag, flStart, flPos = true, input.Position, floatLagBtn.Position end end)
    floatLagBtn.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then flDrag = false end end)
    UIS.InputChanged:Connect(function(input) if flDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local d = input.Position - flStart; floatLagBtn.Position = UDim2.new(flPos.X.Scale, flPos.X.Offset + d.X, flPos.Y.Scale, flPos.Y.Offset + d.Y) end end)
    floatLagBtn.MouseButton1Click:Connect(function() if not freezing then doFreeze() end end)

    -- Noclip
    RS.Stepped:Connect(function() if Config.Noclip and P.Character then for _, part in ipairs(P.Character:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide = false end end end end)

    -- Load Fake Map
    local function loadFakeMap(mapId)
        if not mapId or mapId == "" then return end; local char = P.Character; local root = char and char:FindFirstChild("HumanoidRootPart"); if not root then return end
        root.Anchored = true; local originalPos = root.Position; root.CFrame = CFrame.new(root.Position.X, 5000, root.Position.Z)
        task.spawn(function()
            local success, objs = pcall(function() return game:GetObjects("rbxassetid://" .. mapId) end)
            if success and objs[1] then
                local map = objs[1]; map.Parent = workspace; task.wait(1); local targetPart = map:FindFirstChildWhichIsA("BasePart", true)
                if targetPart then root.CFrame = targetPart.CFrame + Vector3.new(0, 5, 0) else root.CFrame = CFrame.new(0, 10, 0) end
            else root.CFrame = CFrame.new(originalPos) end; root.Anchored = false
        end)
    end

    -- GẮN SỰ KIỆN UI
    createButton(tabMain, "⚡ KÍCH HOẠT FREEZE (LAG)", doFreeze)
    createToggle(tabMain, "Bật Nút Lag Nổi", false, function(state) floatLagBtn.Visible = state end)
    
    createToggle(tabFarm, "Auto Farm Tickets", false, function(state) Config.FarmTickets = state end)
    createToggle(tabFarm, "Sky Farm (Trên Trời)", false, function(state) Config.SkyFarm = state; if state then createSafePlatform("sky") else destroySafePlatform() end end)
    createToggle(tabFarm, "Under Map Farm (Dưới Đất)", false, function(state) Config.UnderMapFarm = state; if state then createSafePlatform("under") else destroySafePlatform() end end)

    createToggle(tabCombat, "Anti Nextbot", false, function(state) Config.AntiNextbot = state end)
    createToggle(tabCombat, "Auto Revive (Cứu Team)", false, function(state) Config.AutoRevive = state end)
    createToggle(tabCombat, "Noclip (Xuyên Tường)", false, function(state) Config.Noclip = state end)

    createToggle(tabFPS, "Tối Ưu Textures", false, function(state) Config.FPS_RemoveTextures = state; setFPSBoost() end)
    createToggle(tabFPS, "Ẩn Hiệu Ứng", false, function(state) Config.FPS_HideEffects = state; setFPSBoost() end)
    createToggle(tabFPS, "Ẩn Người Chơi Khác", false, function(state) Config.FPS_HidePlayers = state; setFPSBoost() end)
    createToggle(tabFPS, "Low GFX (Đồ Họa Thấp)", false, function(state) Config.FPS_LowGFX = state; setFPSBoost() end)
    createToggle(tabFPS, "Tắt Bóng (Shadow)", false, function(state) Config.FPS_NoShadows = state; setFPSBoost() end)
    createToggle(tabFPS, "Fullbright", false, function(state) Config.FPS_Fullbright = state; setFPSBoost() end)

    local mapIdBox = createTextBox(tabMap, "Nhập Map ID...", "13336839729")
    createButton(tabMap, "🏗️ Load Fake Map", function() loadFakeMap(mapIdBox.Text) end)

    toggleMenu(true)
end

startMain()