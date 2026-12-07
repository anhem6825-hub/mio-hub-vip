\local P = game:GetService("Players").LocalPlayer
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
    MaxPower = 250, AngleFromVertical = 45, SpeedMultiplier = 1.2, MaxHorizSpeed = 300,
}

local Config = {
    FarmTickets = false, FarmMode = "TP", FarmDelay = 0.2, SafeFarmMode = "None", 
    SkyY = 280, UnderMapY = -120, AntiNextbot = false, AntiDistance = 28, 
    AutoRevive = false, Noclip = false, Busy = false,
    FPS_RemoveTextures = false, FPS_HidePlayers = false, FPS_HideEffects = false, 
    FPS_LowGFX = false, FPS_NoShadows = false, FPS_Fullbright = false,
}

local OriginalState = { 
    Textures = setmetatable({}, {__mode = "k"}), 
    Effects = setmetatable({}, {__mode = "k"}), 
    PlayersHidden = setmetatable({}, {__mode = "k"}),
    Lighting = {}, Quality = nil 
}

local Connections = {}
local function addConn(conn) table.insert(Connections, conn) end
local function clearConns()
    for _, c in ipairs(Connections) do
        if typeof(c) == "RBXScriptConnection" then pcall(function() c:Disconnect() end)
        elseif type(c) == "thread" then pcall(task.cancel, c) end
    end
    table.clear(Connections)
end

-- ==========================================
-- HÀM TÌM FOLDER & HRP
-- ==========================================
local BotFolder, TicketsFolder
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

table.insert(Connections, task.spawn(function()
    while true do
        task.wait(2)
        if not BotFolder or not BotFolder.Parent then BotFolder = findFolder({{"Players"}, {"Game", "Players"}, {"Game", "Bots"}}) end
        if not TicketsFolder or not TicketsFolder.Parent then TicketsFolder = findFolder({{"Effects", "Tickets"}, {"Game", "Effects", "Tickets"}, {"Game", "Tickets"}}) end
    end
end))

local function getHRP()
    local char = P.Character
    local h = char and char:FindFirstChildOfClass("Humanoid")
    if not h or h.Health <= 0 then return nil end
    return char:FindFirstChild("HumanoidRootPart")
end

-- ==========================================
-- LOGIC FARM VÉ & PLATFORM (Fix lỗi 3, 5, 7)
-- ==========================================
local safePlatform, platformMode, returnCF = nil, nil, nil
local isGoingToTicket = false
local skipTickets = setmetatable({}, {__mode = "k"})

local function createSafePlatform(mode)
    if safePlatform then safePlatform:Destroy() end
    local y = mode == "sky" and Config.SkyY or Config.UnderMapY
    safePlatform = Instance.new("Part")
    safePlatform.Name = "MioSafePlatform"; safePlatform.Size = Vector3.new(50, 1, 50); safePlatform.Anchored = true
    safePlatform.CanCollide = true; safePlatform.Transparency = 0.5; safePlatform.Material = Enum.Material.SmoothPlastic
    safePlatform.Color = mode == "sky" and Color3.fromRGB(255, 105, 180) or Color3.fromRGB(50, 50, 50)
    safePlatform.Parent = workspace
    
    local hrp = getHRP()
    if hrp then safePlatform.CFrame = CFrame.new(hrp.Position.X, y, hrp.Position.Z); hrp.CFrame = safePlatform.CFrame + Vector3.new(0, 3.5, 0) end
end

local function destroySafePlatform()
    if safePlatform then safePlatform:Destroy() safePlatform = nil end
    platformMode = nil
    returnCF = nil
end

local function getClosestTicket(hrp)
    if not TicketsFolder then return nil end
    local closest, closestDist = nil, math.huge
    for _, ticket in ipairs(TicketsFolder:GetChildren()) do
        local part = ticket:IsA("BasePart") and ticket or ticket:FindFirstChildWhichIsA("BasePart")
        if part and part.Parent and (not skipTickets[part] or skipTickets[part] < os.clock()) then
            local dist = (hrp.Position - part.Position).Magnitude
            if dist < closestDist then closestDist = dist closest = part end
        end
    end
    return closest
end

table.insert(Connections, task.spawn(function()
    while true do
        task.wait(0.1)
        local ok, err = pcall(function()
            if Config.Busy then return end
            
            if not Config.FarmTickets or Config.SafeFarmMode == "None" then
                if safePlatform then
                    local h = getHRP(); if h and returnCF then h.CFrame = returnCF end
                    destroySafePlatform()
                end
                if not Config.FarmTickets then return end
            elseif not safePlatform or not safePlatform.Parent or platformMode ~= Config.SafeFarmMode then
                local h = getHRP(); if h and not returnCF then returnCF = h.CFrame end
                createSafePlatform(Config.SafeFarmMode); platformMode = Config.SafeFarmMode
            end

            if not Config.FarmTickets or isGoingToTicket then return end
            local hrp = getHRP()
            if not hrp then return end

            local target = getClosestTicket(hrp)
            if target then
                isGoingToTicket = true
                Config.Busy = true
                if Config.FarmMode == "TP" then 
                    hrp.CFrame = target.CFrame + Vector3.new(0, 2.8, 0)
                    task.wait(Config.FarmDelay)
                else
                    local dist = (hrp.Position - target.Position).Magnitude
                    local dur = math.clamp(dist / 15, 0.1, 1)
                    local tw = TS:Create(hrp, TweenInfo.new(dur, Enum.EasingStyle.Linear), {CFrame = target.CFrame + Vector3.new(0, 2.8, 0)})
                    tw:Play()
                    local t0 = os.clock()
                    while tw.PlaybackState == Enum.PlaybackState.Playing and os.clock() - t0 < dur + 0.5 do task.wait() end
                end
                
                skipTickets[target] = os.clock() + 5
                if safePlatform and safePlatform.Parent then 
                    pcall(function() hrp.CFrame = safePlatform.CFrame + Vector3.new(0, 3.5, 0) end) 
                end
                isGoingToTicket = false
                Config.Busy = false
            end
        end)
        if not ok then Config.Busy = false; warn("[Mio Farm]", err) end
    end
end))

-- ==========================================
-- LOGIC ANTI NEXTBOT & AUTO REVIVE (Fix lỗi 4)
-- ==========================================
table.insert(Connections, task.spawn(function()
    while true do
        task.wait(0.1)
        local ok, err = pcall(function()
            if not Config.AntiNextbot or not BotFolder or Config.Busy then return end
            local hrp = getHRP()
            if not hrp then return end
            for _, bot in ipairs(BotFolder:GetChildren()) do
                if bot:IsA("Model") and not game.Players:FindFirstChild(bot.Name) then
                    local root = bot:FindFirstChild("HumanoidRootPart") or bot:FindFirstChildWhichIsA("BasePart")
                    if root and (hrp.Position - root.Position).Magnitude < Config.AntiDistance then
                        local dir = Vector3.new(hrp.Position.X - root.Position.X, 0, hrp.Position.Z - root.Position.Z)
                        if dir.Magnitude > 0 then hrp.CFrame = hrp.CFrame + dir.Unit * 20 end
                    end
                end
            end
        end)
        if not ok then Config.Busy = false; warn("[Mio AntiBot]", err) end
    end
end))

local reviveCD = setmetatable({}, {__mode = "k"})
table.insert(Connections, task.spawn(function()
    while true do
        task.wait(0.5)
        local ok, err = pcall(function()
            if not Config.AutoRevive or Config.Busy then return end
            local hrp = getHRP()
            if not hrp then return end
            
            for _, plr in ipairs(game.Players:GetPlayers()) do
                if plr ~= P and plr.Character then
                    local targetChar = plr.Character
                    local targetRoot = targetChar:FindFirstChild("HumanoidRootPart")
                    for _, v in ipairs(targetChar:GetDescendants()) do
                        if v:IsA("ProximityPrompt") and v.Enabled and (v.ActionText:lower():find("revive") or v.Name:lower():find("revive") or v.ActionText:lower():find("help up")) and (reviveCD[v] or 0) < os.clock() then
                            if targetRoot and not Config.Busy then
                                Config.Busy = true
                                local oldCF = hrp.CFrame
                                hrp.CFrame = targetRoot.CFrame * CFrame.new(0, 0, 3.5)
                                task.wait(0.1)
                                pcall(function() v:InputHoldBegin() end)
                                task.wait((v.HoldDuration or 4.5) + 0.3)
                                pcall(function() v:InputHoldEnd() end)
                                reviveCD[v] = os.clock() + 8
                                
                                if safePlatform and safePlatform.Parent then pcall(function() hrp.CFrame = safePlatform.CFrame + Vector3.new(0, 3.5, 0) end)
                                else pcall(function() hrp.CFrame = oldCF end) end
                                task.wait(1)
                                Config.Busy = false
                            end
                        end
                    end
                end
            end
        end)
        if not ok then Config.Busy = false; warn("[Mio Revive]", err) end
    end
end))

-- ==========================================
-- LOGIC FPS BOOST (Fix lỗi 6, 7)
-- ==========================================
local function applyFPSBoost()
    if Config.FPS_RemoveTextures then
        for _, v in ipairs(workspace:GetDescendants()) do
            if (v:IsA("Texture") or v:IsA("Decal")) and v.Transparency < 1 then 
                OriginalState.Textures[v] = v.Transparency
                pcall(function() v.Transparency = 1 end) 
            end
            if v:IsA("MeshPart") and v.TextureID ~= "" then
                OriginalState.Textures[v] = v.TextureID
                pcall(function() v.TextureID = "" end)
            end
        end
    else
        for obj, val in pairs(OriginalState.Textures) do
            if obj and obj.Parent then
                if type(val) == "number" then pcall(function() obj.Transparency = val end)
                else pcall(function() obj.TextureID = val end) end
            end
        end
        table.clear(OriginalState.Textures)
    end

    for _, v in ipairs(workspace:GetDescendants()) do
        if v:IsA("ParticleEmitter") or v:IsA("Trail") or v:IsA("Beam") or v:IsA("Fire") or v:IsA("Smoke") then
            if Config.FPS_HideEffects then
                if OriginalState.Effects[v] == nil then OriginalState.Effects[v] = v.Enabled end
                v.Enabled = false
            elseif OriginalState.Effects[v] ~= nil then
                v.Enabled = OriginalState.Effects[v]
                OriginalState.Effects[v] = nil
            end
        end
    end

    for _, plr in ipairs(game.Players:GetPlayers()) do
        if plr ~= P and plr.Character then
            for _, part in ipairs(plr.Character:GetDescendants()) do
                if part:IsA("BasePart") then
                    if Config.FPS_HidePlayers then 
                        if OriginalState.PlayersHidden[part] == nil then
                            OriginalState.PlayersHidden[part] = part.LocalTransparencyModifier
                        end
                        part.LocalTransparencyModifier = 1
                    elseif OriginalState.PlayersHidden[part] ~= nil then
                        part.LocalTransparencyModifier = OriginalState.PlayersHidden[part]
                        OriginalState.PlayersHidden[part] = nil
                    end
                end
            end
        end
    end

    if Config.FPS_LowGFX then 
        pcall(function() 
            if not OriginalState.Quality then OriginalState.Quality = settings().Rendering.QualityLevel end
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 
        end) 
    else
        pcall(function() 
            if OriginalState.Quality then 
                settings().Rendering.QualityLevel = OriginalState.Quality
                OriginalState.Quality = nil
            end
        end)
    end

    if Config.FPS_NoShadows then 
        if OriginalState.Lighting.GlobalShadows == nil then OriginalState.Lighting.GlobalShadows = Lighting.GlobalShadows end
        Lighting.GlobalShadows = false 
    elseif OriginalState.Lighting.GlobalShadows ~= nil then 
        Lighting.GlobalShadows = OriginalState.Lighting.GlobalShadows
        OriginalState.Lighting.GlobalShadows = nil
    end
    
    if Config.FPS_Fullbright then
        if not OriginalState.Lighting.Brightness then
            OriginalState.Lighting.Brightness = Lighting.Brightness; OriginalState.Lighting.ClockTime = Lighting.ClockTime
            OriginalState.Lighting.FogEnd = Lighting.FogEnd; OriginalState.Lighting.OutdoorAmbient = Lighting.OutdoorAmbient
        end
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 100000; Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
    elseif OriginalState.Lighting.Brightness then
        Lighting.Brightness = OriginalState.Lighting.Brightness; Lighting.ClockTime = OriginalState.Lighting.ClockTime
        Lighting.FogEnd = OriginalState.Lighting.FogEnd; Lighting.OutdoorAmbient = OriginalState.Lighting.OutdoorAmbient
        OriginalState.Lighting.Brightness = nil
    end
end

-- ==========================================
-- NOCLIP LOGIC (Fix lỗi RS chưa dùng)
-- ==========================================
local noclipConn
local function updateNoclip()
    if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    if Config.Noclip then
        noclipConn = RS.Stepped:Connect(function()
            local char = P.Character
            if char then
                for _, part in ipairs(char:GetDescendants()) do
                    if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
                end
            end
        end)
        table.insert(Connections, noclipConn)
    end
end

-- ==========================================
-- DỌN DẸP TOÀN BỘ KHI CHẠY LẠI SCRIPT
-- ==========================================
local env = (getgenv and getgenv()) or _G
if env.MioCleanup then pcall(env.MioCleanup) end
env.MioCleanup = function()
    clearConns()
    if safePlatform then safePlatform:Destroy(); safePlatform = nil end
    platformMode = nil; returnCF = nil
    local h = getHRP(); if h then h.Anchored = false end
    for k in pairs(Config) do if tostring(k):sub(1,4) == "FPS_" then Config[k] = false end end
    pcall(applyFPSBoost)
    if PG:FindFirstChild("MioHub") then PG.MioHub:Destroy() end
end

-- ==========================================
-- GIAO DIỆN MIO HUB
-- ==========================================
local function startMain()
    if PG:FindFirstChild("MioHub") then PG.MioHub:Destroy() end
    local function mk(cls, props, parent) 
        local o = Instance.new(cls)
        for k, v in pairs(props) do o[k] = v end
        o.Parent = parent
        return o 
    end

    local C_Bg, C_Sidebar, C_Accent = Color3.fromRGB(12, 12, 12), Color3.fromRGB(18, 18, 18), Color3.fromRGB(255, 105, 180)
    local C_Text, C_SubText, C_Item = Color3.fromRGB(240, 240, 240), Color3.fromRGB(140, 140, 140), Color3.fromRGB(25, 25, 25)

    local sg = mk("ScreenGui", {Name = "MioHub", ResetOnSpawn = false, DisplayOrder = 999, IgnoreGuiInset = true}, PG)
    
    local uiScale = Instance.new("UIScale", sg)
    local function updateScale()
        if sg.AbsoluteSize.X < 600 then uiScale.Scale = 0.6
        elseif sg.AbsoluteSize.X < 900 then uiScale.Scale = 0.8
        else uiScale.Scale = 1 end
    end
    addConn(sg:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale))
    updateScale()

    -- Nút MIO (Fix lỗi kéo thả bị kẹt)
    local floatBtn = mk("TextButton", {Size = UDim2.new(0, 70, 0, 30), Position = UDim2.new(0, 20, 0, 20), BackgroundColor3 = C_Bg, Text = "MIO", TextColor3 = C_Accent, Font = Enum.Font.GothamBlack, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 10}, sg)
    mk("UICorner", {CornerRadius = UDim.new(0.2, 0)}, floatBtn); mk("UIStroke", {Color = C_Accent, Thickness = 1.5}, floatBtn)
    
    local fbDrag, fbStart, fbPos, fbMoved
    addConn(floatBtn.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then fbDrag, fbStart, fbPos, fbMoved = true, input.Position, floatBtn.Position, false end end))
    addConn(UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then fbDrag = false end end))
    addConn(UIS.InputChanged:Connect(function(input) if fbDrag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then local d = input.Position - fbStart; if d.Magnitude > 3 then fbMoved = true end; floatBtn.Position = UDim2.new(fbPos.X.Scale, fbPos.X.Offset + d.X/uiScale.Scale, fbPos.Y.Scale, fbPos.Y.Offset + d.Y/uiScale.Scale) end end))

    local main = mk("Frame", {Size = UDim2.new(0, 500, 0, 320), Position = UDim2.fromScale(0.5, 0.5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_Bg, BorderSizePixel = 0, ClipsDescendants = true, Visible = false}, sg)
    mk("UICorner", {CornerRadius = UDim.new(0.02, 0)}, main); mk("UIStroke", {Color = C_Accent, Thickness = 1.5, Transparency = 0.2}, main)
    
    local topBar = mk("Frame", {Size = UDim2.new(1, 0, 0, 35), BackgroundTransparency = 1}, main)
    local logoFrame = mk("Frame", {Size = UDim2.new(0, 100, 0, 35), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1}, topBar)
    mk("TextLabel", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = "MIO", TextColor3 = C_Accent, Font = Enum.Font.GothamBlack, TextSize = 14}, logoFrame)
    
    -- Hoa đào bay
    task.spawn(function()
        while main.Parent do
            if main.Visible then
                local petal = mk("Frame", {Size = UDim2.new(0, math.random(3, 6), 0, math.random(3, 6)), BackgroundColor3 = Color3.fromRGB(255, 182, 193), BorderSizePixel = 0, Position = UDim2.new(0.5, math.random(-30, 30), 0.5, math.random(-20, 20)), BackgroundTransparency = 0, ZIndex = 5}, logoFrame)
                mk("UICorner", {CornerRadius = UDim.new(0.5, 0)}, petal)
                TS:Create(petal, TweenInfo.new(math.random(10, 20)/10, Enum.EasingStyle.Linear), {Position = UDim2.new(0.5, math.random(-40, 40), 0.5, math.random(20, 50)), BackgroundTransparency = 1, Size = UDim2.new(0, 1, 0, 1), Rotation = math.random(-180, 180)}):Play()
                task.delay(2, function() petal:Destroy() end)
            end
            task.wait(0.2)
        end
    end)

    local btnClose = mk("TextButton", {Size = UDim2.new(0, 30, 0, 30), Position = UDim2.new(1, -35, 0, 2), BackgroundTransparency = 1, Text = "X", TextColor3 = C_SubText, Font = Enum.Font.GothamBold, TextSize = 14, BorderSizePixel = 0}, topBar)

    -- Hàm Toggle Menu (Đã đưa animation vào đúng chỗ)
    local function toggleMenu(show)
        if show then
            local btnAbsPos, btnAbsSize = floatBtn.AbsolutePosition, floatBtn.AbsoluteSize
            local ring = mk("Frame", {Size = UDim2.new(0,0,0,0), Position = UDim2.new((btnAbsPos.X + btnAbsSize.X/2)/sg.AbsoluteSize.X, 0, (btnAbsPos.Y + btnAbsSize.Y/2)/sg.AbsoluteSize.Y, 0), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_Accent, BackgroundTransparency = 0.6, BorderSizePixel = 0, ZIndex = 50}, sg)
            mk("UICorner", {CornerRadius = UDim.new(1, 0)}, ring); TS:Create(ring, TweenInfo.new(0.4, Enum.EasingStyle.Quart), {Size = UDim2.new(0, 1500, 0, 1500), BackgroundTransparency = 1}):Play(); task.delay(0.4, function() ring:Destroy() end)
            floatBtn.Visible = false; main.Visible = true; main.Size = UDim2.new(0, 0, 0, 0); main.Rotation = -5
            TS:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Size = UDim2.new(0, 500, 0, 320), Rotation = 0}):Play()
            
            -- Animation trượt tab
            for i, tab in ipairs(tabs) do
                local origPos = tab.origPos
                tab.btn.Position = UDim2.new(-1, 0, origPos.Y.Scale, origPos.Y.Offset)
                TS:Create(tab.btn, TweenInfo.new(0.3 + (i*0.05), Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = origPos}):Play()
            end
        else 
            main.Visible = false; floatBtn.Visible = true 
        end
    end

    addConn(floatBtn.MouseButton1Click:Connect(function() if not fbMoved then toggleMenu(true) end end))
    addConn(btnClose.MouseButton1Click:Connect(function() toggleMenu(false) end))
    addConn(UIS.InputBegan:Connect(function(input, gp) if gp then return end; if input.KeyCode == Enum.KeyCode.RightShift then toggleMenu(not main.Visible) end end))
    
    local sidebar = mk("Frame", {Size = UDim2.new(0, 130, 1, -45), Position = UDim2.new(0, 10, 0, 40), BackgroundColor3 = C_Sidebar, BorderSizePixel = 0}, main)
    mk("UICorner", {CornerRadius = UDim.new(0.04, 0)}, sidebar); mk("TextLabel", {Size = UDim2.new(1, 0, 0, 20), Position = UDim2.new(0, 0, 1, -25), BackgroundTransparency = 1, Text = "cre by mio", TextColor3 = C_SubText, Font = Enum.Font.GothamBold, TextSize = 12, TextTransparency = 0.4, BorderSizePixel = 0}, sidebar)
    
    local content = mk("Frame", {Size = UDim2.new(1, -160, 1, -45), Position = UDim2.new(0, 150, 0, 40), BackgroundTransparency = 1}, main)

    local tabs = {}
    local function createTab(name, order)
        local btn = mk("TextButton", {Size = UDim2.new(1, -10, 0, 35), Position = UDim2.new(0, 5, 0, 5 + (order * 40)), BackgroundColor3 = C_Item, Text = "  " .. name, TextColor3 = C_SubText, Font = Enum.Font.GothamSemibold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0, AutoButtonColor = false}, sidebar)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, btn); local origPos = btn.Position
        local page = mk("ScrollingFrame", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false, ScrollBarThickness = 2, ScrollBarImageColor3 = C_Accent, BorderSizePixel = 0}, content)
        local layout = mk("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}, page)
        addConn(layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() page.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 20) end))
        table.insert(tabs, {btn = btn, page = page, origPos = origPos}); return page
    end

    local function switchTab(index)
        for i, tab in ipairs(tabs) do
            if i == index then TS:Create(tab.btn, TweenInfo.new(0.2), {BackgroundColor3 = C_Accent, TextColor3 = C_Bg}):Play(); tab.page.Visible = true
            else TS:Create(tab.btn, TweenInfo.new(0.2), {BackgroundColor3 = C_Item, TextColor3 = C_SubText}):Play(); tab.page.Visible = false end
        end
    end

    local tabMain, tabFarm, tabCombat, tabFPS = createTab("Chức năng", 0), createTab("Farm Vé", 1), createTab("Chiến đấu", 2), createTab("FPS Boost", 3)
    switchTab(1); for i, tab in ipairs(tabs) do addConn(tab.btn.MouseButton1Click:Connect(function() switchTab(i) end)) end

    local function createButton(parent, text, callback)
        local b = mk("TextButton", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C_Item, Text = text, TextColor3 = C_Text, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0, AutoButtonColor = false, LayoutOrder = #parent:GetChildren()}, parent)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, b); local stroke = mk("UIStroke", {Color = C_Accent, Thickness = 1, Transparency = 0.8}, b)
        addConn(b.MouseEnter:Connect(function() TS:Create(stroke, TweenInfo.new(0.1), {Transparency = 0}):Play(); b.BackgroundColor3 = Color3.fromRGB(40, 40, 40) end))
        addConn(b.MouseLeave:Connect(function() TS:Create(stroke, TweenInfo.new(0.1), {Transparency = 0.8}):Play(); b.BackgroundColor3 = C_Item end))
        addConn(b.MouseButton1Click:Connect(callback)); return b
    end

    local function createToggle(parent, text, default, callback)
        local f = mk("Frame", {Size = UDim2.new(1, 0, 0, 38), BackgroundColor3 = C_Item, LayoutOrder = #parent:GetChildren(), BorderSizePixel = 0}, parent)
        mk("UICorner", {CornerRadius = UDim.new(0.1, 0)}, f); mk("TextLabel", {Size = UDim2.new(1, -50, 1, 0), Position = UDim2.new(0, 10, 0, 0), BackgroundTransparency = 1, Text = text, TextColor3 = C_Text, Font = Enum.Font.GothamSemibold, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, BorderSizePixel = 0}, f)
        local switchBg = mk("Frame", {Size = UDim2.new(0, 36, 0, 20), Position = UDim2.new(1, -46, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = default and C_Accent or Color3.fromRGB(60, 60, 60), BorderSizePixel = 0}, f)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, switchBg); local knob = mk("Frame", {Size = UDim2.new(0, 16, 0, 16), Position = default and UDim2.new(1, -18, 0.5, 0) or UDim2.new(0, 2, 0.5, 0), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = default and C_Bg or C_Accent, BorderSizePixel = 0}, switchBg)
        mk("UICorner", {CornerRadius = UDim.new(1, 0)}, knob); local state = default
        local btnHit = mk("TextButton", {Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Text = ""}, f)
        addConn(btnHit.MouseButton1Click:Connect(function()
            state = not state; if state then TS:Create(switchBg, TweenInfo.new(0.15), {BackgroundColor3 = C_Accent}):Play(); TS:Create(knob, TweenInfo.new(0.15), {Position = UDim2.new(1, -18, 0.5, 0), BackgroundColor3 = C_Bg}):Play()
            else TS:Create(switchBg, TweenInfo.new(0.15), {BackgroundColor3 = Color3.fromRGB(60, 60, 60)}):Play(); TS:Create(knob, TweenInfo.new(0.15), {Position = UDim2.new(0, 2, 0.5, 0), BackgroundColor3 = C_Accent}):Play() end
            if callback then callback(state) end
        end)); return f
    end

    -- Kéo thả Menu (Fix lỗi UIScale lệch)
    local dragging, dragInput, dragStart, startPos
    addConn(topBar.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragStart = input.Position; startPos = main.Position end end))
    addConn(topBar.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end))
    addConn(UIS.InputEnded:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end end))
    addConn(UIS.InputChanged:Connect(function(input) if input == dragInput and dragging then local delta = input.Position - dragStart; main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X/uiScale.Scale, startPos.Y.Scale, startPos.Y.Offset + delta.Y/uiScale.Scale) end end))

    -- LOGIC FREEZE & BO
