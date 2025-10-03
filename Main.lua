local repo = "https://raw.githubusercontent.com/deividcomsono/Obsidian/main/"
local Library = loadstring(game:HttpGet(repo .. "Library.lua"))()
local ThemeManager = loadstring(game:HttpGet(repo .. "addons/ThemeManager.lua"))()
local SaveManager = loadstring(game:HttpGet(repo .. "addons/SaveManager.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Window Setup
local Window = Library:CreateWindow({
    Title = "LURK HACK ESP",
    Footer = "version: v1.0",
    Icon = 95816097006870,
    NotifySide = "Right",
    ShowCustomCursor = true,
})

local Tabs = {
    Main = Window:AddTab("ESP Settings", "eye"),
    Visual = Window:AddTab("Visual Options", "palette"),
    Advanced = Window:AddTab("Advanced", "settings"),
    Info = Window:AddTab("Player Info", "users"),
    UI = Window:AddTab("UI Settings", "sliders"),
}

-- ESP Settings with extended options
local ESPSettings = {
    Enabled = false,
    Box = false,
    BoxFilled = false,
    BoxRounded = false,
    BoxThickness = 2,
    BoxWidth = 80,
    BoxHeight = 120,
    BoxFillTransparency = 0.1,
    Name = false,
    NameSize = 16,
    DisplayName = true,
    Health = false,
    HealthSize = 14,
    HealthBar = false,
    HealthBarWidth = 3,
    HealthBarStyle = "Vertical",
    ArmorBar = false,
    ArmorBarWidth = 3,
    Stud = false,
    StudSize = 14,
    Skeleton = false,
    SkeletonThickness = 2,
    Highlight = false,
    HighlightTransparency = 0.5,
    Tracer = false,
    TracerFrom = "Bottom",
    TracerThickness = 1,
    LookTracer = false,
    LookTracerThickness = 2,
    Arrow = false,
    ArrowSize = 20,
    Chams = false,
    ChamsTransparency = 0.5,
    OutOfView = false,
    OutOfViewSize = 15,
    Weapon = false,
    WeaponSize = 14,
    Flags = false,
    FlagsSize = 12,
    SnapLines = false,
    HeadDot = false,
    HeadDotSize = 8,
    BoxColor = Color3.fromRGB(255, 0, 0),
    BoxFillColor = Color3.fromRGB(255, 0, 0),
    NameColor = Color3.fromRGB(255, 255, 255),
    HealthColor = Color3.fromRGB(0, 255, 0),
    HealthBarColorLow = Color3.fromRGB(255, 0, 0),
    HealthBarColorMid = Color3.fromRGB(255, 255, 0),
    HealthBarColorHigh = Color3.fromRGB(0, 255, 0),
    ArmorBarColor = Color3.fromRGB(0, 150, 255),
    StudColor = Color3.fromRGB(255, 255, 0),
    SkeletonColor = Color3.fromRGB(255, 255, 255),
    HighlightColor = Color3.fromRGB(255, 0, 255),
    TracerColor = Color3.fromRGB(0, 255, 255),
    LookTracerColor = Color3.fromRGB(255, 100, 0),
    ArrowColor = Color3.fromRGB(255, 0, 0),
    ChamsColor = Color3.fromRGB(255, 0, 255),
    OutOfViewColor = Color3.fromRGB(255, 0, 0),
    WeaponColor = Color3.fromRGB(255, 200, 0),
    FlagsColor = Color3.fromRGB(255, 255, 255),
    HeadDotColor = Color3.fromRGB(255, 0, 0),
    Transparency = 1,
    TeamCheck = false,
    TeamColor = false,
    MaxDistance = 5000,
    ShowOffscreen = true,
    UseDistanceFade = true,
    FadeStart = 3000,
    RainbowMode = false,
    RainbowSpeed = 1,
    PerformanceMode = false,
    UpdateRate = 60,
    ShowLocalTeam = false,
}

-- Player tracking data
local PlayerData = {}
local ESPVisuals = {}
local RainbowHue = 0

-- Performance optimization
local lastUpdate = tick()
local updateInterval = 1 / ESPSettings.UpdateRate

-- Utility: Rainbow color
local function GetRainbowColor()
    RainbowHue = (RainbowHue + ESPSettings.RainbowSpeed * 0.001) % 1
    return Color3.fromHSV(RainbowHue, 1, 1)
end

-- Utility: Get distance fade alpha
local function GetDistanceFade(distance)
    if not ESPSettings.UseDistanceFade then return 1 end
    if distance < ESPSettings.FadeStart then return 1 end
    local fadeRange = ESPSettings.MaxDistance - ESPSettings.FadeStart
    local fadeAmount = (ESPSettings.MaxDistance - distance) / fadeRange
    return math.max(0.2, fadeAmount)
end

-- Utility: Check if player is visible
local function IsVisible(character)
    local root = character:FindFirstChild("HumanoidRootPart")
    if not root then return false end
    
    local distance = (Camera.CFrame.Position - root.Position).Magnitude
    if distance > ESPSettings.MaxDistance then return false end
    
    local screenPos, onScreen = Camera:WorldToViewportPoint(root.Position)
    return onScreen or ESPSettings.ShowOffscreen
end

-- Utility: Get health color gradient with mid-point
local function GetHealthColor(healthPercent)
    if healthPercent > 0.5 then
        local t = (healthPercent - 0.5) * 2
        return ESPSettings.HealthBarColorMid:Lerp(ESPSettings.HealthBarColorHigh, t)
    else
        local t = healthPercent * 2
        return ESPSettings.HealthBarColorLow:Lerp(ESPSettings.HealthBarColorMid, t)
    end
end

-- Utility: Get team color
local function GetTeamColor(player)
    if player.Team then
        return player.Team.TeamColor.Color
    end
    return Color3.fromRGB(255, 255, 255)
end

-- Utility: Get equipped weapon
local function GetWeapon(character)
    for _, tool in ipairs(character:GetChildren()) do
        if tool:IsA("Tool") then
            return tool.Name
        end
    end
    return "None"
end

-- Utility: Get player flags
local function GetFlags(player, character)
    local flags = {}
    local humanoid = character:FindFirstChild("Humanoid")
    
    if humanoid then
        if humanoid.Sit then table.insert(flags, "SIT") end
        if humanoid.PlatformStand then table.insert(flags, "STUN") end
        if humanoid.Jump then table.insert(flags, "JUMP") end
    end
    
    if character:FindFirstChildOfClass("ForceField") then
        table.insert(flags, "FF")
    end
    
    return table.concat(flags, " | ")
end

-- Track player data
local function UpdatePlayerData(player)
    if not PlayerData[player] then
        PlayerData[player] = {
            LastPosition = nil,
            Velocity = Vector3.new(0, 0, 0),
            Speed = 0,
        }
    end
    
    local character = player.Character
    if character then
        local root = character:FindFirstChild("HumanoidRootPart")
        if root then
            if PlayerData[player].LastPosition then
                local delta = root.Position - PlayerData[player].LastPosition
                PlayerData[player].Velocity = delta
                PlayerData[player].Speed = delta.Magnitude
            end
            PlayerData[player].LastPosition = root.Position
        end
    end
end

-- Create ESP visuals for a player
local function CreateESP(player)
    if player == LocalPlayer then return end
    
    local character = player.Character
    if not character then return end

    local humanoid = character:FindFirstChild("Humanoid")
    local rootPart = character:FindFirstChild("HumanoidRootPart")
    if not humanoid or not rootPart then return end

    if ESPVisuals[player] then
        DestroyESP(player)
    end

    ESPVisuals[player] = {}

    -- Filled Box Background
    if ESPSettings.BoxFilled then
        local boxFill = Drawing.new("Square")
        boxFill.Thickness = 1
        boxFill.Filled = true
        boxFill.Transparency = ESPSettings.BoxFillTransparency
        boxFill.Color = ESPSettings.BoxFillColor
        boxFill.Visible = false
        ESPVisuals[player].BoxFill = boxFill
    end

    -- Box ESP
    if ESPSettings.Box then
        local box = Drawing.new("Square")
        box.Thickness = ESPSettings.BoxThickness
        box.Filled = false
        box.Transparency = ESPSettings.Transparency
        box.Color = ESPSettings.BoxColor
        box.Visible = false
        ESPVisuals[player].Box = box
    end

    -- Name ESP
    if ESPSettings.Name then
        local name = Drawing.new("Text")
        name.Size = ESPSettings.NameSize
        name.Center = true
        name.Outline = true
        name.Color = ESPSettings.NameColor
        name.Text = ESPSettings.DisplayName and player.DisplayName or player.Name
        name.Visible = false
        ESPVisuals[player].Name = name
    end

    -- Health Text
    if ESPSettings.Health then
        local health = Drawing.new("Text")
        health.Size = ESPSettings.HealthSize
        health.Center = true
        health.Outline = true
        health.Color = ESPSettings.HealthColor
        health.Visible = false
        ESPVisuals[player].Health = health
    end

    -- Health Bar
    if ESPSettings.HealthBar then
        local healthBarBg = Drawing.new("Square")
        healthBarBg.Thickness = 1
        healthBarBg.Filled = true
        healthBarBg.Color = Color3.fromRGB(0, 0, 0)
        healthBarBg.Transparency = 0.5
        healthBarBg.Visible = false
        
        local healthBar = Drawing.new("Square")
        healthBar.Thickness = 1
        healthBar.Filled = true
        healthBar.Color = ESPSettings.HealthBarColorHigh
        healthBar.Transparency = ESPSettings.Transparency
        healthBar.Visible = false
        
        ESPVisuals[player].HealthBarBg = healthBarBg
        ESPVisuals[player].HealthBar = healthBar
    end

    -- Armor Bar
    if ESPSettings.ArmorBar then
        local armorBarBg = Drawing.new("Square")
        armorBarBg.Thickness = 1
        armorBarBg.Filled = true
        armorBarBg.Color = Color3.fromRGB(0, 0, 0)
        armorBarBg.Transparency = 0.5
        armorBarBg.Visible = false
        
        local armorBar = Drawing.new("Square")
        armorBar.Thickness = 1
        armorBar.Filled = true
        armorBar.Color = ESPSettings.ArmorBarColor
        armorBar.Transparency = ESPSettings.Transparency
        armorBar.Visible = false
        
        ESPVisuals[player].ArmorBarBg = armorBarBg
        ESPVisuals[player].ArmorBar = armorBar
    end

    -- Distance Text
    if ESPSettings.Stud then
        local stud = Drawing.new("Text")
        stud.Size = ESPSettings.StudSize
        stud.Center = true
        stud.Outline = true
        stud.Color = ESPSettings.StudColor
        stud.Visible = false
        ESPVisuals[player].Stud = stud
    end

    -- Weapon Text
    if ESPSettings.Weapon then
        local weapon = Drawing.new("Text")
        weapon.Size = ESPSettings.WeaponSize
        weapon.Center = true
        weapon.Outline = true
        weapon.Color = ESPSettings.WeaponColor
        weapon.Visible = false
        ESPVisuals[player].Weapon = weapon
    end

    -- Flags Text
    if ESPSettings.Flags then
        local flags = Drawing.new("Text")
        flags.Size = ESPSettings.FlagsSize
        flags.Center = true
        flags.Outline = true
        flags.Color = ESPSettings.FlagsColor
        flags.Visible = false
        ESPVisuals[player].Flags = flags
    end

    -- Head Dot
    if ESPSettings.HeadDot then
        local headDot = Drawing.new("Circle")
        headDot.Radius = ESPSettings.HeadDotSize
        headDot.Filled = true
        headDot.Color = ESPSettings.HeadDotColor
        headDot.Transparency = ESPSettings.Transparency
        headDot.Visible = false
        ESPVisuals[player].HeadDot = headDot
    end

    -- Skeleton
    if ESPSettings.Skeleton then
        local skeleton = {}
        local bones = {
            {"Head", "UpperTorso"},
            {"UpperTorso", "LowerTorso"},
            {"LowerTorso", "LeftUpperLeg"},
            {"LowerTorso", "RightUpperLeg"},
            {"LeftUpperLeg", "LeftLowerLeg"},
            {"RightUpperLeg", "RightLowerLeg"},
            {"UpperTorso", "LeftUpperArm"},
            {"UpperTorso", "RightUpperArm"},
            {"LeftUpperArm", "LeftLowerArm"},
            {"RightUpperArm", "RightLowerArm"},
            {"LeftLowerLeg", "LeftFoot"},
            {"RightLowerLeg", "RightFoot"},
            {"LeftLowerArm", "LeftHand"},
            {"RightLowerArm", "RightHand"},
        }
        
        for _, bone in ipairs(bones) do
            local line = Drawing.new("Line")
            line.Thickness = ESPSettings.SkeletonThickness
            line.Color = ESPSettings.SkeletonColor
            line.Transparency = ESPSettings.Transparency
            line.Visible = false
            skeleton[bone[1] .. "_" .. bone[2]] = {line = line, bones = bone}
        end
        ESPVisuals[player].Skeleton = skeleton
    end

    -- Highlight (Chams)
    if ESPSettings.Highlight then
        local highlight = Instance.new("Highlight")
        highlight.Adornee = character
        highlight.FillColor = ESPSettings.HighlightColor
        highlight.OutlineColor = ESPSettings.HighlightColor
        highlight.FillTransparency = ESPSettings.HighlightTransparency
        highlight.OutlineTransparency = 0
        highlight.Parent = character
        ESPVisuals[player].Highlight = highlight
    end

    -- Chams (Alternative highlight)
    if ESPSettings.Chams and not ESPSettings.Highlight then
        local highlight = Instance.new("Highlight")
        highlight.Adornee = character
        highlight.FillColor = ESPSettings.ChamsColor
        highlight.OutlineColor = ESPSettings.ChamsColor
        highlight.FillTransparency = ESPSettings.ChamsTransparency
        highlight.OutlineTransparency = 0.5
        highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        highlight.Parent = character
        ESPVisuals[player].Chams = highlight
    end

    -- Tracer
    if ESPSettings.Tracer then
        local tracer = Drawing.new("Line")
        tracer.Thickness = ESPSettings.TracerThickness
        tracer.Color = ESPSettings.TracerColor
        tracer.Transparency = ESPSettings.Transparency
        tracer.Visible = false
        ESPVisuals[player].Tracer = tracer
    end

    -- Look Direction Tracer
    if ESPSettings.LookTracer then
        local lookTracer = Drawing.new("Line")
        lookTracer.Thickness = ESPSettings.LookTracerThickness
        lookTracer.Color = ESPSettings.LookTracerColor
        lookTracer.Transparency = ESPSettings.Transparency
        lookTracer.Visible = false
        ESPVisuals[player].LookTracer = lookTracer
    end

    -- Out of View Arrow
    if ESPSettings.OutOfView then
        local arrow = Drawing.new("Triangle")
        arrow.Color = ESPSettings.OutOfViewColor
        arrow.Filled = true
        arrow.Transparency = ESPSettings.Transparency
        arrow.Visible = false
        ESPVisuals[player].Arrow = arrow
    end
end

-- Destroy ESP for a player
function DestroyESP(player)
    if ESPVisuals[player] then
        for key, visual in pairs(ESPVisuals[player]) do
            if key == "Skeleton" then
                for _, data in pairs(visual) do
                    pcall(function() data.line:Remove() end)
                end
            elseif key == "Highlight" or key == "Chams" then
                pcall(function() visual:Destroy() end)
            else
                pcall(function() visual:Remove() end)
            end
        end
        ESPVisuals[player] = nil
    end
    PlayerData[player] = nil
end

-- Update ESP visuals
local function UpdateESP()
    if not ESPSettings.Enabled then
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
        end
        return
    end

    -- Performance optimization
    local currentTime = tick()
    if ESPSettings.PerformanceMode and (currentTime - lastUpdate) < updateInterval then
        return
    end
    lastUpdate = currentTime

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            UpdatePlayerData(player)
            
            local character = player.Character
            local rootPart = character and character:FindFirstChild("HumanoidRootPart")
            local humanoid = character and character:FindFirstChild("Humanoid")
            local head = character and character:FindFirstChild("Head")

            if character and rootPart and humanoid and humanoid.Health > 0 then
                -- Team check
                if ESPSettings.TeamCheck and player.Team == LocalPlayer.Team and not ESPSettings.ShowLocalTeam then
                    if ESPVisuals[player] then
                        for key, visual in pairs(ESPVisuals[player]) do
                            if key ~= "Highlight" and key ~= "Chams" and key ~= "Skeleton" then
                                pcall(function() visual.Visible = false end)
                            elseif key == "Skeleton" then
                                for _, data in pairs(visual) do
                                    pcall(function() data.line.Visible = false end)
                                end
                            end
                        end
                    end
                    continue
                end

                if not ESPVisuals[player] then
                    CreateESP(player)
                end

                local visible = IsVisible(character)
                if not visible and not ESPSettings.OutOfView then
                    for key, visual in pairs(ESPVisuals[player] or {}) do
                        if key ~= "Highlight" and key ~= "Chams" and key ~= "Skeleton" and key ~= "Arrow" then
                            pcall(function() visual.Visible = false end)
                        elseif key == "Skeleton" then
                            for _, data in pairs(visual) do
                                pcall(function() data.line.Visible = false end)
                            end
                        end
                    end
                    continue
                end

                local screenPos, onScreen = Camera:WorldToViewportPoint(rootPart.Position)
                local distance = (LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") and 
                                (LocalPlayer.Character.HumanoidRootPart.Position - rootPart.Position).Magnitude) or 0

                local fadeAlpha = GetDistanceFade(distance) * ESPSettings.Transparency
                
                -- Get dynamic color
                local dynamicColor = ESPSettings.RainbowMode and GetRainbowColor() or 
                                   (ESPSettings.TeamColor and GetTeamColor(player) or ESPSettings.BoxColor)

                -- Box calculations
                local boxWidth = ESPSettings.BoxWidth
                local boxHeight = ESPSettings.BoxHeight
                local topLeft = Vector2.new(screenPos.X - boxWidth / 2, screenPos.Y - boxHeight / 2)

                -- Update Filled Box
                if ESPSettings.BoxFilled and ESPVisuals[player].BoxFill then
                    ESPVisuals[player].BoxFill.Position = topLeft
                    ESPVisuals[player].BoxFill.Size = Vector2.new(boxWidth, boxHeight)
                    ESPVisuals[player].BoxFill.Color = dynamicColor
                    ESPVisuals[player].BoxFill.Transparency = ESPSettings.BoxFillTransparency
                    ESPVisuals[player].BoxFill.Visible = onScreen
                end

                -- Update Box
                if ESPSettings.Box and ESPVisuals[player].Box then
                    ESPVisuals[player].Box.Position = topLeft
                    ESPVisuals[player].Box.Size = Vector2.new(boxWidth, boxHeight)
                    ESPVisuals[player].Box.Color = dynamicColor
                    ESPVisuals[player].Box.Thickness = ESPSettings.BoxThickness
                    ESPVisuals[player].Box.Transparency = fadeAlpha
                    ESPVisuals[player].Box.Visible = onScreen
                end

                -- Update Name
                if ESPSettings.Name and ESPVisuals[player].Name then
                    ESPVisuals[player].Name.Position = Vector2.new(screenPos.X, topLeft.Y - ESPSettings.NameSize - 2)
                    ESPVisuals[player].Name.Color = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.NameColor
                    ESPVisuals[player].Name.Size = ESPSettings.NameSize
                    ESPVisuals[player].Name.Text = ESPSettings.DisplayName and player.DisplayName or player.Name
                    ESPVisuals[player].Name.Transparency = fadeAlpha
                    ESPVisuals[player].Name.Visible = onScreen
                end

                -- Update Health Text
                local verticalOffset = 2
                if ESPSettings.Health and ESPVisuals[player].Health then
                    local hp = math.floor(humanoid.Health)
                    local maxHp = math.floor(humanoid.MaxHealth)
                    ESPVisuals[player].Health.Text = string.format("%d/%d HP", hp, maxHp)
                    ESPVisuals[player].Health.Position = Vector2.new(screenPos.X, topLeft.Y + boxHeight + verticalOffset)
                    ESPVisuals[player].Health.Color = ESPSettings.HealthColor
                    ESPVisuals[player].Health.Size = ESPSettings.HealthSize
                    ESPVisuals[player].Health.Transparency = fadeAlpha
                    ESPVisuals[player].Health.Visible = onScreen
                    verticalOffset = verticalOffset + ESPSettings.HealthSize + 2
                end

                -- Update Health Bar
                if ESPSettings.HealthBar and ESPVisuals[player].HealthBar and ESPVisuals[player].HealthBarBg then
                    local healthPercent = humanoid.Health / humanoid.MaxHealth
                    
                    if ESPSettings.HealthBarStyle == "Vertical" then
                        local barHeight = boxHeight * healthPercent
                        local barX = topLeft.X - ESPSettings.HealthBarWidth - 2
                        
                        ESPVisuals[player].HealthBarBg.Position = Vector2.new(barX, topLeft.Y)
                        ESPVisuals[player].HealthBarBg.Size = Vector2.new(ESPSettings.HealthBarWidth, boxHeight)
                        ESPVisuals[player].HealthBarBg.Visible = onScreen
                        
                        ESPVisuals[player].HealthBar.Position = Vector2.new(barX, topLeft.Y + (boxHeight - barHeight))
                        ESPVisuals[player].HealthBar.Size = Vector2.new(ESPSettings.HealthBarWidth, barHeight)
                    else -- Horizontal
                        local barWidth = boxWidth * healthPercent
                        local barY = topLeft.Y + boxHeight + 2
                        
                        ESPVisuals[player].HealthBarBg.Position = Vector2.new(topLeft.X, barY)
                        ESPVisuals[player].HealthBarBg.Size = Vector2.new(boxWidth, ESPSettings.HealthBarWidth)
                        ESPVisuals[player].HealthBarBg.Visible = onScreen
                        
                        ESPVisuals[player].HealthBar.Position = Vector2.new(topLeft.X, barY)
                        ESPVisuals[player].HealthBar.Size = Vector2.new(barWidth, ESPSettings.HealthBarWidth)
                    end
                    
                    ESPVisuals[player].HealthBar.Color = GetHealthColor(healthPercent)
                    ESPVisuals[player].HealthBar.Transparency = fadeAlpha
                    ESPVisuals[player].HealthBar.Visible = onScreen
                end

                -- Update Armor Bar
                if ESPSettings.ArmorBar and ESPVisuals[player].ArmorBar and ESPVisuals[player].ArmorBarBg then
                    local armor = math.max(0, humanoid.MaxHealth - 100)
                    local armorPercent = armor / 100
                    
                    local barX = topLeft.X + boxWidth + 2
                    local barHeight = boxHeight * math.min(armorPercent, 1)
                    
                    ESPVisuals[player].ArmorBarBg.Position = Vector2.new(barX, topLeft.Y)
                    ESPVisuals[player].ArmorBarBg.Size = Vector2.new(ESPSettings.ArmorBarWidth, boxHeight)
                    ESPVisuals[player].ArmorBarBg.Visible = onScreen and armor > 0
                    
                    ESPVisuals[player].ArmorBar.Position = Vector2.new(barX, topLeft.Y + (boxHeight - barHeight))
                    ESPVisuals[player].ArmorBar.Size = Vector2.new(ESPSettings.ArmorBarWidth, barHeight)
                    ESPVisuals[player].ArmorBar.Color = ESPSettings.ArmorBarColor
                    ESPVisuals[player].ArmorBar.Transparency = fadeAlpha
                    ESPVisuals[player].ArmorBar.Visible = onScreen and armor > 0
                end

                -- Update Distance
                if ESPSettings.Stud and ESPVisuals[player].Stud then
                    ESPVisuals[player].Stud.Text = string.format("%.0f studs", distance)
                    ESPVisuals[player].Stud.Position = Vector2.new(screenPos.X, topLeft.Y + boxHeight + verticalOffset)
                    ESPVisuals[player].Stud.Color = ESPSettings.StudColor
                    ESPVisuals[player].Stud.Size = ESPSettings.StudSize
                    ESPVisuals[player].Stud.Transparency = fadeAlpha
                    ESPVisuals[player].Stud.Visible = onScreen
                    verticalOffset = verticalOffset + ESPSettings.StudSize + 2
                end

                -- Update Weapon
                if ESPSettings.Weapon and ESPVisuals[player].Weapon then
                    local weaponName = GetWeapon(character)
                    ESPVisuals[player].Weapon.Text = weaponName
                    ESPVisuals[player].Weapon.Position = Vector2.new(screenPos.X, topLeft.Y + boxHeight + verticalOffset)
                    ESPVisuals[player].Weapon.Color = ESPSettings.WeaponColor
                    ESPVisuals[player].Weapon.Size = ESPSettings.WeaponSize
                    ESPVisuals[player].Weapon.Transparency = fadeAlpha
                    ESPVisuals[player].Weapon.Visible = onScreen
                    verticalOffset = verticalOffset + ESPSettings.WeaponSize + 2
                end

                -- Update Flags
                if ESPSettings.Flags and ESPVisuals[player].Flags then
                    local flagsText = GetFlags(player, character)
                    if flagsText ~= "" then
                        ESPVisuals[player].Flags.Text = flagsText
                        ESPVisuals[player].Flags.Position = Vector2.new(screenPos.X, topLeft.Y + boxHeight + verticalOffset)
                        ESPVisuals[player].Flags.Color = ESPSettings.FlagsColor
                        ESPVisuals[player].Flags.Size = ESPSettings.FlagsSize
                        ESPVisuals[player].Flags.Transparency = fadeAlpha
                        ESPVisuals[player].Flags.Visible = onScreen
                    else
                        ESPVisuals[player].Flags.Visible = false
                    end
                end

                -- Update Head Dot
                if ESPSettings.HeadDot and ESPVisuals[player].HeadDot and head then
                    local headPos, headOnScreen = Camera:WorldToViewportPoint(head.Position)
                    if headOnScreen then
                        ESPVisuals[player].HeadDot.Position = Vector2.new(headPos.X, headPos.Y)
                        ESPVisuals[player].HeadDot.Radius = ESPSettings.HeadDotSize
                        ESPVisuals[player].HeadDot.Color = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.HeadDotColor
                        ESPVisuals[player].HeadDot.Transparency = fadeAlpha
                        ESPVisuals[player].HeadDot.Visible = true
                    else
                        ESPVisuals[player].HeadDot.Visible = false
                    end
                end

                -- Update Skeleton
                if ESPSettings.Skeleton and ESPVisuals[player].Skeleton then
                    for _, data in pairs(ESPVisuals[player].Skeleton) do
                        local bone = data.bones
                        local line = data.line
                        local part1 = character:FindFirstChild(bone[1])
                        local part2 = character:FindFirstChild(bone[2])
                        
                        if part1 and part2 then
                            local pos1, on1 = Camera:WorldToViewportPoint(part1.Position)
                            local pos2, on2 = Camera:WorldToViewportPoint(part2.Position)
                            
                            if on1 and on2 then
                                line.From = Vector2.new(pos1.X, pos1.Y)
                                line.To = Vector2.new(pos2.X, pos2.Y)
                                line.Color = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.SkeletonColor
                                line.Thickness = ESPSettings.SkeletonThickness
                                line.Transparency = fadeAlpha
                                line.Visible = true
                            else
                                line.Visible = false
                            end
                        else
                            line.Visible = false
                        end
                    end
                end

                -- Update Highlight
                if ESPSettings.Highlight and ESPVisuals[player].Highlight then
                    ESPVisuals[player].Highlight.FillColor = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.HighlightColor
                    ESPVisuals[player].Highlight.OutlineColor = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.HighlightColor
                    ESPVisuals[player].Highlight.FillTransparency = ESPSettings.HighlightTransparency
                end

                -- Update Chams
                if ESPSettings.Chams and ESPVisuals[player].Chams then
                    ESPVisuals[player].Chams.FillColor = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.ChamsColor
                    ESPVisuals[player].Chams.OutlineColor = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.ChamsColor
                    ESPVisuals[player].Chams.FillTransparency = ESPSettings.ChamsTransparency
                end

                -- Update Tracer
                if ESPSettings.Tracer and ESPVisuals[player].Tracer then
                    local screenSize = Camera.ViewportSize
                    local fromPos = ESPSettings.TracerFrom == "Bottom" and 
                                   Vector2.new(screenSize.X / 2, screenSize.Y) or 
                                   (ESPSettings.TracerFrom == "Center" and Vector2.new(screenSize.X / 2, screenSize.Y / 2) or
                                   Vector2.new(screenSize.X / 2, 0))
                    
                    local toPos = Vector2.new(screenPos.X, topLeft.Y + boxHeight)
                    
                    ESPVisuals[player].Tracer.From = fromPos
                    ESPVisuals[player].Tracer.To = toPos
                    ESPVisuals[player].Tracer.Color = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.TracerColor
                    ESPVisuals[player].Tracer.Thickness = ESPSettings.TracerThickness
                    ESPVisuals[player].Tracer.Transparency = fadeAlpha
                    ESPVisuals[player].Tracer.Visible = onScreen
                end

                -- Update Look Direction Tracer
                if ESPSettings.LookTracer and ESPVisuals[player].LookTracer and head then
                    local headPos, headVisible = Camera:WorldToViewportPoint(head.Position)
                    if headVisible then
                        local lookVector = head.CFrame.LookVector * 50
                        local lookEndPos, lookEndVisible = Camera:WorldToViewportPoint(head.Position + lookVector)
                        
                        if lookEndVisible then
                            ESPVisuals[player].LookTracer.From = Vector2.new(headPos.X, headPos.Y)
                            ESPVisuals[player].LookTracer.To = Vector2.new(lookEndPos.X, lookEndPos.Y)
                            ESPVisuals[player].LookTracer.Color = ESPSettings.LookTracerColor
                            ESPVisuals[player].LookTracer.Thickness = ESPSettings.LookTracerThickness
                            ESPVisuals[player].LookTracer.Transparency = fadeAlpha
                            ESPVisuals[player].LookTracer.Visible = true
                        else
                            ESPVisuals[player].LookTracer.Visible = false
                        end
                    else
                        ESPVisuals[player].LookTracer.Visible = false
                    end
                end

                -- Update Out of View Arrow
                if ESPSettings.OutOfView and ESPVisuals[player].Arrow and not onScreen then
                    local screenSize = Camera.ViewportSize
                    local screenCenter = Vector2.new(screenSize.X / 2, screenSize.Y / 2)
                    
                    local direction = (Vector2.new(screenPos.X, screenPos.Y) - screenCenter).Unit
                    local angle = math.atan2(direction.Y, direction.X)
                    
                    local edgeMargin = 50
                    local arrowPos = screenCenter + direction * (math.min(screenSize.X, screenSize.Y) / 2 - edgeMargin)
                    
                    local size = ESPSettings.OutOfViewSize
                    local point1 = arrowPos + Vector2.new(math.cos(angle) * size, math.sin(angle) * size)
                    local point2 = arrowPos + Vector2.new(math.cos(angle + 2.5) * size * 0.6, math.sin(angle + 2.5) * size * 0.6)
                    local point3 = arrowPos + Vector2.new(math.cos(angle - 2.5) * size * 0.6, math.sin(angle - 2.5) * size * 0.6)
                    
                    ESPVisuals[player].Arrow.PointA = point1
                    ESPVisuals[player].Arrow.PointB = point2
                    ESPVisuals[player].Arrow.PointC = point3
                    ESPVisuals[player].Arrow.Color = ESPSettings.RainbowMode and GetRainbowColor() or ESPSettings.OutOfViewColor
                    ESPVisuals[player].Arrow.Transparency = fadeAlpha
                    ESPVisuals[player].Arrow.Visible = true
                else
                    if ESPVisuals[player].Arrow then
                        ESPVisuals[player].Arrow.Visible = false
                    end
                end
            else
                DestroyESP(player)
            end
        end
    end
end

-- RenderStepped connection
local espConnection = RunService.RenderStepped:Connect(UpdateESP)

-- Player setup
local function SetupPlayer(player)
    if player == LocalPlayer then return end

    player.CharacterAdded:Connect(function(character)
        task.wait(0.1)
        if ESPSettings.Enabled then
            character:WaitForChild("HumanoidRootPart", 5)
            character:WaitForChild("Humanoid", 5)
            CreateESP(player)
        end
    end)

    player.CharacterRemoving:Connect(function()
        DestroyESP(player)
    end)

    if player.Character and ESPSettings.Enabled then
        CreateESP(player)
    end
end

for _, player in ipairs(Players:GetPlayers()) do
    SetupPlayer(player)
end

Players.PlayerAdded:Connect(SetupPlayer)
Players.PlayerRemoving:Connect(DestroyESP)

-- UI Controls - Main ESP Tab
local MainGroup = Tabs.Main:AddLeftGroupbox("Core ESP", "eye")
local MainGroup2 = Tabs.Main:AddRightGroupbox("Additional ESP", "layers")

MainGroup:AddToggle("ESPEnabled", {
    Text = "Enable ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Enabled = Value
        if Value then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    CreateESP(player)
                end
            end
        else
            for player in pairs(ESPVisuals) do
                DestroyESP(player)
            end
        end
    end,
})

MainGroup:AddToggle("ESPBox", {
    Text = "Box ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Box = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("BoxColor", {
    Default = ESPSettings.BoxColor,
    Title = "Box Color",
    Callback = function(Value)
        ESPSettings.BoxColor = Value
    end,
})

MainGroup:AddToggle("BoxFilled", {
    Text = "Filled Box",
    Default = false,
    Callback = function(Value)
        ESPSettings.BoxFilled = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("BoxFillColor", {
    Default = ESPSettings.BoxFillColor,
    Title = "Fill Color",
    Callback = function(Value)
        ESPSettings.BoxFillColor = Value
    end,
})

MainGroup:AddToggle("ESPName", {
    Text = "Name ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Name = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("NameColor", {
    Default = ESPSettings.NameColor,
    Title = "Name Color",
    Callback = function(Value)
        ESPSettings.NameColor = Value
    end,
})

MainGroup:AddToggle("DisplayName", {
    Text = "Show Display Name",
    Default = true,
    Callback = function(Value)
        ESPSettings.DisplayName = Value
    end,
})

MainGroup:AddToggle("ESPHealth", {
    Text = "Health Text",
    Default = false,
    Callback = function(Value)
        ESPSettings.Health = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("HealthColor", {
    Default = ESPSettings.HealthColor,
    Title = "Health Color",
    Callback = function(Value)
        ESPSettings.HealthColor = Value
    end,
})

MainGroup:AddToggle("ESPHealthBar", {
    Text = "Health Bar",
    Default = false,
    Callback = function(Value)
        ESPSettings.HealthBar = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("HealthBarHigh", {
    Default = ESPSettings.HealthBarColorHigh,
    Title = "HP High",
    Callback = function(Value)
        ESPSettings.HealthBarColorHigh = Value
    end,
}):AddColorPicker("HealthBarMid", {
    Default = ESPSettings.HealthBarColorMid,
    Title = "HP Mid",
    Callback = function(Value)
        ESPSettings.HealthBarColorMid = Value
    end,
}):AddColorPicker("HealthBarLow", {
    Default = ESPSettings.HealthBarColorLow,
    Title = "HP Low",
    Callback = function(Value)
        ESPSettings.HealthBarColorLow = Value
    end,
})

MainGroup:AddDropdown("HealthBarStyle", {
    Values = {"Vertical", "Horizontal"},
    Default = "Vertical",
    Text = "Health Bar Style",
    Callback = function(Value)
        ESPSettings.HealthBarStyle = Value
    end,
})

MainGroup:AddToggle("ESPStud", {
    Text = "Distance ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Stud = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("StudColor", {
    Default = ESPSettings.StudColor,
    Title = "Distance Color",
    Callback = function(Value)
        ESPSettings.StudColor = Value
    end,
})

-- Additional ESP
MainGroup2:AddToggle("ESPSkeleton", {
    Text = "Skeleton ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Skeleton = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("SkeletonColor", {
    Default = ESPSettings.SkeletonColor,
    Title = "Skeleton Color",
    Callback = function(Value)
        ESPSettings.SkeletonColor = Value
    end,
})

MainGroup2:AddToggle("ESPHighlight", {
    Text = "Highlight ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Highlight = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("HighlightColor", {
    Default = ESPSettings.HighlightColor,
    Title = "Highlight Color",
    Callback = function(Value)
        ESPSettings.HighlightColor = Value
    end,
})

MainGroup2:AddToggle("ESPChams", {
    Text = "Chams (Wallhack)",
    Default = false,
    Callback = function(Value)
        ESPSettings.Chams = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("ChamsColor", {
    Default = ESPSettings.ChamsColor,
    Title = "Chams Color",
    Callback = function(Value)
        ESPSettings.ChamsColor = Value
    end,
})

MainGroup2:AddToggle("ESPTracer", {
    Text = "Tracer ESP",
    Default = false,
    Callback = function(Value)
        ESPSettings.Tracer = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("TracerColor", {
    Default = ESPSettings.TracerColor,
    Title = "Tracer Color",
    Callback = function(Value)
        ESPSettings.TracerColor = Value
    end,
})

MainGroup2:AddToggle("LookTracer", {
    Text = "Look Direction",
    Default = false,
    Callback = function(Value)
        ESPSettings.LookTracer = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("LookTracerColor", {
    Default = ESPSettings.LookTracerColor,
    Title = "Look Color",
    Callback = function(Value)
        ESPSettings.LookTracerColor = Value
    end,
})

MainGroup2:AddToggle("HeadDot", {
    Text = "Head Dot",
    Default = false,
    Callback = function(Value)
        ESPSettings.HeadDot = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("HeadDotColor", {
    Default = ESPSettings.HeadDotColor,
    Title = "Head Dot Color",
    Callback = function(Value)
        ESPSettings.HeadDotColor = Value
    end,
})

MainGroup2:AddToggle("OutOfView", {
    Text = "Off-Screen Arrows",
    Default = false,
    Callback = function(Value)
        ESPSettings.OutOfView = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("OutOfViewColor", {
    Default = ESPSettings.OutOfViewColor,
    Title = "Arrow Color",
    Callback = function(Value)
        ESPSettings.OutOfViewColor = Value
    end,
})

MainGroup2:AddToggle("ESPWeapon", {
    Text = "Weapon Display",
    Default = false,
    Callback = function(Value)
        ESPSettings.Weapon = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("WeaponColor", {
    Default = ESPSettings.WeaponColor,
    Title = "Weapon Color",
    Callback = function(Value)
        ESPSettings.WeaponColor = Value
    end,
})

MainGroup2:AddToggle("ESPFlags", {
    Text = "Status Flags",
    Default = false,
    Callback = function(Value)
        ESPSettings.Flags = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("FlagsColor", {
    Default = ESPSettings.FlagsColor,
    Title = "Flags Color",
    Callback = function(Value)
        ESPSettings.FlagsColor = Value
    end,
})

MainGroup2:AddToggle("ArmorBar", {
    Text = "Armor Bar (Experimental)",
    Default = false,
    Callback = function(Value)
        ESPSettings.ArmorBar = Value
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
            if ESPSettings.Enabled then CreateESP(player) end
        end
    end,
}):AddColorPicker("ArmorBarColor", {
    Default = ESPSettings.ArmorBarColor,
    Title = "Armor Color",
    Callback = function(Value)
        ESPSettings.ArmorBarColor = Value
    end,
})

-- Visual Options Tab
local VisualGroup = Tabs.Visual:AddLeftGroupbox("Appearance", "palette")
local VisualGroup2 = Tabs.Visual:AddRightGroupbox("Size Settings", "move-diagonal")

VisualGroup:AddToggle("RainbowMode", {
    Text = "Rainbow Mode",
    Default = false,
    Callback = function(Value)
        ESPSettings.RainbowMode = Value
    end,
})

VisualGroup:AddSlider("RainbowSpeed", {
    Text = "Rainbow Speed",
    Default = 1,
    Min = 0.1,
    Max = 5,
    Rounding = 1,
    Callback = function(Value)
        ESPSettings.RainbowSpeed = Value
    end,
})

VisualGroup:AddToggle("TeamColor", {
    Text = "Use Team Colors",
    Default = false,
    Callback = function(Value)
        ESPSettings.TeamColor = Value
    end,
})

VisualGroup:AddSlider("ESPTransparency", {
    Text = "ESP Transparency",
    Default = 1,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        ESPSettings.Transparency = Value
    end,
})

VisualGroup:AddSlider("BoxFillTransparency", {
    Text = "Fill Transparency",
    Default = 0.1,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        ESPSettings.BoxFillTransparency = Value
    end,
})

VisualGroup:AddSlider("HighlightTransparency", {
    Text = "Highlight Transparency",
    Default = 0.5,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        ESPSettings.HighlightTransparency = Value
    end,
})

VisualGroup:AddSlider("ChamsTransparency", {
    Text = "Chams Transparency",
    Default = 0.5,
    Min = 0,
    Max = 1,
    Rounding = 2,
    Callback = function(Value)
        ESPSettings.ChamsTransparency = Value
    end,
})

VisualGroup2:AddSlider("BoxWidth", {
    Text = "Box Width",
    Default = 80,
    Min = 40,
    Max = 200,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.BoxWidth = Value
    end,
})

VisualGroup2:AddSlider("BoxHeight", {
    Text = "Box Height",
    Default = 120,
    Min = 60,
    Max = 250,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.BoxHeight = Value
    end,
})

VisualGroup2:AddSlider("BoxThickness", {
    Text = "Box Thickness",
    Default = 2,
    Min = 1,
    Max = 6,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.BoxThickness = Value
    end,
})

VisualGroup2:AddSlider("NameSize", {
    Text = "Name Size",
    Default = 16,
    Min = 8,
    Max = 28,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.NameSize = Value
    end,
})

VisualGroup2:AddSlider("HealthSize", {
    Text = "Health Text Size",
    Default = 14,
    Min = 8,
    Max = 24,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.HealthSize = Value
    end,
})

VisualGroup2:AddSlider("HealthBarWidth", {
    Text = "Health Bar Width",
    Default = 3,
    Min = 2,
    Max = 10,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.HealthBarWidth = Value
    end,
})

VisualGroup2:AddSlider("ArmorBarWidth", {
    Text = "Armor Bar Width",
    Default = 3,
    Min = 2,
    Max = 10,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.ArmorBarWidth = Value
    end,
})

VisualGroup2:AddSlider("StudSize", {
    Text = "Distance Size",
    Default = 14,
    Min = 8,
    Max = 24,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.StudSize = Value
    end,
})

VisualGroup2:AddSlider("WeaponSize", {
    Text = "Weapon Size",
    Default = 14,
    Min = 8,
    Max = 22,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.WeaponSize = Value
    end,
})

VisualGroup2:AddSlider("FlagsSize", {
    Text = "Flags Size",
    Default = 12,
    Min = 8,
    Max = 20,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.FlagsSize = Value
    end,
})

VisualGroup2:AddSlider("SkeletonThickness", {
    Text = "Skeleton Thickness",
    Default = 2,
    Min = 1,
    Max = 5,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.SkeletonThickness = Value
    end,
})

VisualGroup2:AddSlider("TracerThickness", {
    Text = "Tracer Thickness",
    Default = 1,
    Min = 1,
    Max = 6,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.TracerThickness = Value
    end,
})

VisualGroup2:AddSlider("LookTracerThickness", {
    Text = "Look Tracer Thickness",
    Default = 2,
    Min = 1,
    Max = 5,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.LookTracerThickness = Value
    end,
})

VisualGroup2:AddSlider("HeadDotSize", {
    Text = "Head Dot Size",
    Default = 8,
    Min = 4,
    Max = 20,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.HeadDotSize = Value
    end,
})

VisualGroup2:AddSlider("OutOfViewSize", {
    Text = "Off-Screen Arrow Size",
    Default = 15,
    Min = 10,
    Max = 30,
    Rounding = 0,
    Callback = function(Value)
        ESPSettings.OutOfViewSize = Value
    end,
})

-- Advanced Settings Tab
local AdvGroup = Tabs.Advanced:AddLeftGroupbox("Filters", "filter")
local AdvGroup2 = Tabs.Advanced:AddRightGroupbox("Performance", "zap")

AdvGroup:AddToggle("TeamCheck", {
    Text = "Team Check",
    Default = false,
    Callback = function(Value)
        ESPSettings.TeamCheck = Value
    end,
})

AdvGroup:AddToggle("ShowLocalTeam", {
    Text = "Show Teammates",
    Default = false,
    Callback = function(Value)
        ESPSettings.ShowLocalTeam = Value
    end,
})

AdvGroup:AddToggle("ShowOffscreen", {
    Text = "Show Offscreen",
    Default = true,
    Callback = function(Value)
        ESPSettings.ShowOffscreen = Value
    end,
})

AdvGroup:AddSlider("MaxDistance", {
    Text = "Max Distance",
    Default = 5000,
    Min = 100,
    Max = 15000,
    Rounding = 0,
    Suffix = " studs",
    Callback = function(Value)
        ESPSettings.MaxDistance = Value
    end,
})

AdvGroup:AddToggle("UseDistanceFade", {
    Text = "Distance Fade",
    Default = true,
    Callback = function(Value)
        ESPSettings.UseDistanceFade = Value
    end,
})

AdvGroup:AddSlider("FadeStart", {
    Text = "Fade Start Distance",
    Default = 3000,
    Min = 500,
    Max = 10000,
    Rounding = 0,
    Suffix = " studs",
    Callback = function(Value)
        ESPSettings.FadeStart = Value
    end,
})

AdvGroup:AddDropdown("TracerFrom", {
    Values = {"Bottom", "Center", "Top"},
    Default = "Bottom",
    Text = "Tracer From",
    Callback = function(Value)
        ESPSettings.TracerFrom = Value
    end,
})

AdvGroup2:AddToggle("PerformanceMode", {
    Text = "Performance Mode",
    Default = false,
    Callback = function(Value)
        ESPSettings.PerformanceMode = Value
    end,
})

AdvGroup2:AddSlider("UpdateRate", {
    Text = "Update Rate (FPS)",
    Default = 60,
    Min = 15,
    Max = 144,
    Rounding = 0,
    Suffix = " FPS",
    Callback = function(Value)
        ESPSettings.UpdateRate = Value
        updateInterval = 1 / Value
    end,
})

AdvGroup2:AddLabel("Performance Info")
AdvGroup2:AddLabel("Lower update rate = better performance")
AdvGroup2:AddLabel("Disable unused features for FPS boost")

AdvGroup2:AddButton({
    Text = "Refresh All ESP",
    Func = function()
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
        end
        if ESPSettings.Enabled then
            for _, player in ipairs(Players:GetPlayers()) do
                if player ~= LocalPlayer and player.Character then
                    CreateESP(player)
                end
            end
        end
        Library:Notify("ESP Refreshed!", 3)
    end,
})

AdvGroup2:AddButton({
    Text = "Clear All ESP",
    Func = function()
        for player in pairs(ESPVisuals) do
            DestroyESP(player)
        end
        Library:Notify("All ESP Cleared!", 3)
    end,
})

-- Player Info Tab
local InfoGroup = Tabs.Info:AddLeftGroupbox("Statistics", "bar-chart")

InfoGroup:AddLabel("ESP Status: Inactive")
local playerCountLabel = InfoGroup:AddLabel("Players Visible: 0")
local fpsLabel = InfoGroup:AddLabel("FPS: 0")

-- Update info
local lastFPSUpdate = tick()
local frameCount = 0
RunService.RenderStepped:Connect(function()
    frameCount = frameCount + 1
    if tick() - lastFPSUpdate >= 1 then
        local fps = frameCount
        fpsLabel:SetText("FPS: " .. fps)
        frameCount = 0
        lastFPSUpdate = tick()
        
        local visibleCount = 0
        for player, visuals in pairs(ESPVisuals) do
            if visuals.Box and visuals.Box.Visible then
                visibleCount = visibleCount + 1
            end
        end
        playerCountLabel:SetText("Players Visible: " .. visibleCount .. "/" .. (#Players:GetPlayers() - 1))
    end
end)

-- Theme and Save Manager
ThemeManager:SetLibrary(Library)
SaveManager:SetLibrary(Library)
SaveManager:IgnoreThemeSettings()
SaveManager:SetIgnoreIndexes({"MenuKeybind"})
ThemeManager:SetFolder("ESPVisualsPro")
SaveManager:SetFolder("ESPVisualsPro/configs")
SaveManager:BuildConfigSection(Tabs.UI)
ThemeManager:ApplyToTab(Tabs.UI)

-- Auto-save settings
SaveManager:LoadAutoloadConfig()

-- Keybinds
local MenuGroup = Tabs.UI:AddLeftGroupbox("Menu")
MenuGroup:AddLabel("Menu Keybind"):AddKeyPicker("MenuKeybind", {
    Default = "RightShift",
    NoUI = true,
    Text = "Menu Keybind",
})

Library.ToggleKeybind = Options.MenuKeybind

-- Cleanup on script unload
local function Cleanup()
    if espConnection then
        espConnection:Disconnect()
    end
    for player in pairs(ESPVisuals) do
        DestroyESP(player)
    end
end

game:GetService("Players").LocalPlayer.CharacterRemoving:Connect(Cleanup)

-- Notification
Library:Notify("Lurk Hack v1.0 Loaded!", 5)
Library:Notify("Press " .. Options.MenuKeybind:GetState() .. " to toggle menu", 5)
