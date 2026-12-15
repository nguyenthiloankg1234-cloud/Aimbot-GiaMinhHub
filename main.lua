-- [Gia-Minh-Hub - Advanced Control (Full Features + Dynamic Box & Highlight ESP)]
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.AsiaEpex_Cleanup then pcall(genv.AsiaEpex_Cleanup) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local State = { 
    AimEnabled = false, 
    AimRange = 50, 
    POVSize = 100, 
    WallCheck = false,
    ShowPOV = false, 
    ESP_Enabled = false, 
    ESP_DotSize = 6,
    ESP_NameEnabled = false,
    HighlightESP = false, -- Ảnh 1: Viền người chơi
    BoxESP = false         -- Ảnh 2: Hộp bao quanh
}

local ESP_Dots = {} 
local ESP_Names = {}
local ESP_Boxes = {}
local Highlights = {}

local povCircle = Drawing.new("Circle")
povCircle.Thickness = 1.5; povCircle.Filled = false; povCircle.Color = Color3.fromRGB(255, 255, 255)

genv.AsiaEpex_Cleanup = function()
    pcall(function() povCircle:Remove() end)
    for _, dot in pairs(ESP_Dots) do pcall(function() dot:Remove() end) end
    for _, txt in pairs(ESP_Names) do pcall(function() txt:Remove() end) end
    for _, box in pairs(ESP_Boxes) do pcall(function() box:Remove() end) end
    for _, h in pairs(Highlights) do pcall(function() h:Destroy() end) end
    ESP_Dots = {}
    ESP_Names = {}
    ESP_Boxes = {}
    Highlights = {}
    genv.AsiaEpex_Cleanup = nil
end

RunService.RenderStepped:Connect(function()
    local inset = GuiService:GetGuiInset()
    local viewportSize = Camera.ViewportSize
    local screenCenter = Vector2.new(viewportSize.X / 2, (viewportSize.Y - inset.Y) / 2 + inset.Y)
    
    -- [POV CIRCLE]
    povCircle.Position = screenCenter
    povCircle.Radius = State.POVSize
    povCircle.Visible = State.ShowPOV

    -- [AIMBOT]
    if State.AimEnabled then
        local target = nil
        local closestMag = State.AimRange 
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                local headPart = p.Character.Head
                local headPos = headPart.Position
                
                if State.WallCheck then
                    local ray = Ray.new(Camera.CFrame.Position, (headPos - Camera.CFrame.Position).Unit * 500)
                    local hit = workspace:FindPartOnRay(ray, LocalPlayer.Character)
                    if hit and not hit:IsDescendantOf(p.Character) then continue end
                end

                local pos, onScreen = Camera:WorldToViewportPoint(headPos)
                if onScreen then
                    local mag = (Vector2.new(pos.X, pos.Y) - screenCenter).Magnitude
                    if mag < closestMag then
                        closestMag = mag
                        target = headPos
                    end
                end
            end
        end
        if target then Camera.CFrame = CFrame.new(Camera.CFrame.Position, target) end
    end

    -- [PLAYERS ESP LOOP]
    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer or not p.Character or not p.Character:FindFirstChild("Head") or not p.Character:FindFirstChild("HumanoidRootPart") then
            -- Cleanup khi player chết hoặc rời đi
            if ESP_Dots[p] then ESP_Dots[p].Visible = false end
            if ESP_Names[p] then ESP_Names[p].Visible = false end
            if ESP_Boxes[p] then ESP_Boxes[p].Visible = false end
            if Highlights[p] then Highlights[p].Enabled = false end
            continue
        end

        local character = p.Character
        local head = character.Head
        local rootPart = character.HumanoidRootPart

        -- 1. HIGHLIGHT ESP (Ảnh 1)
        if State.HighlightESP then
            if not Highlights[p] then
                local h = Instance.new("Highlight")
                h.FillTransparency = 1
                h.OutlineTransparency = 0
                h.OutlineColor = Color3.fromRGB(0, 255, 255)
                h.Parent = character
                Highlights[p] = h
            end
            Highlights[p].Enabled = true
        else
            if Highlights[p] then Highlights[p].Enabled = false end
        end

        -- 2. DOT ESP
        if State.ESP_Enabled then
            if not ESP_Dots[p] then
                local d = Drawing.new("Circle")
                d.Filled = true; d.Color = Color3.fromRGB(255, 255, 255)
                ESP_Dots[p] = d
            end
            local dot = ESP_Dots[p]
            dot.Radius = State.ESP_DotSize
            local pos, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.5, 0))
            dot.Visible = onScreen
            if dot.Visible then dot.Position = Vector2.new(pos.X, pos.Y) end
        else
            if ESP_Dots[p] then ESP_Dots[p].Visible = false end
        end

        -- 3. NAME ESP
        if State.ESP_NameEnabled then
            if not ESP_Names[p] then
                local t = Drawing.new("Text")
                t.Size = 14; t.Center = true; t.Outline = true
                t.Color = Color3.fromRGB(255, 255, 255)
                ESP_Names[p] = t
            end
            local txt = ESP_Names[p]
            txt.Text = p.Name
            local pos, onScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 1.8, 0))
            txt.Visible = onScreen
            if txt.Visible then txt.Position = Vector2.new(pos.X, pos.Y) end
        else
            if ESP_Names[p] then ESP_Names[p].Visible = false end
        end

        -- 4. BOX ESP (Ảnh 2 - Tự động co giãn theo khoảng cách)
        if State.BoxESP then
            if not ESP_Boxes[p] then
                local b = Drawing.new("Square")
                b.Thickness = 1.5; b.Filled = false; b.Color = Color3.fromRGB(0, 255, 0)
                ESP_Boxes[p] = b
            end
            local box = ESP_Boxes[p]
            
            local topPos, topOnScreen = Camera:WorldToViewportPoint(head.Position + Vector3.new(0, 0.8, 0))
            local bottomPos, bottomOnScreen = Camera:WorldToViewportPoint(rootPart.Position - Vector3.new(0, 2.5, 0))
            
            if topOnScreen or bottomOnScreen then
                local height = math.abs(bottomPos.Y - topPos.Y)
                local width = height / 2
                box.Size = Vector2.new(width, height)
                box.Position = Vector2.new(topPos.X - width / 2, topPos.Y)
                box.Visible = true
            else
                box.Visible = false
            end
        else
            if ESP_Boxes[p] then ESP_Boxes[p].Visible = false end
        end
    end
end)

-- [UI BUILDER]
local success, Rayfield = pcall(function() return loadstring(game:HttpGet("https://sirius.menu/rayfield"))() end)
if success then
    local Window = Rayfield:CreateWindow({Name = "Gia-Minh-Hub", LoadingTitle = "Gia-Minh-Hub", LoadingSubtitle = "Advanced Control"})
    
    local TabCombat = Window:CreateTab("Combat", "crosshair")
    TabCombat:CreateToggle({Name = "Aimbot Enable", CurrentValue = false, Callback = function(v) State.AimEnabled = v end})
    TabCombat:CreateToggle({Name = "Wall Check", CurrentValue = false, Callback = function(v) State.WallCheck = v end})
    TabCombat:CreateSlider({Name = "Aim Range", Range = {0, 500}, Increment = 5, CurrentValue = 50, Callback = function(v) State.AimRange = v end})
    
    local TabPOV = Window:CreateTab("POV Settings", "circle")
    TabPOV:CreateToggle({Name = "Show POV", CurrentValue = false, Callback = function(v) State.ShowPOV = v end})
    TabPOV:CreateSlider({Name = "POV Size", Range = {0, 500}, Increment = 5, CurrentValue = 100, Callback = function(v) State.POVSize = v end})
    
    local TabESP = Window:CreateTab("Visuals", "eye")
    TabESP:CreateToggle({Name = "Highlight ESP (Viền)", CurrentValue = false, Callback = function(v) State.HighlightESP = v end})
    TabESP:CreateToggle({Name = "Box ESP (Hộp)", CurrentValue = false, Callback = function(v) State.BoxESP = v end})
    TabESP:CreateToggle({Name = "Enable Dot ESP", CurrentValue = false, Callback = function(v) State.ESP_Enabled = v end})
    TabESP:CreateSlider({Name = "Dot Size", Range = {2, 15}, Increment = 1, CurrentValue = 6, Callback = function(v) State.ESP_DotSize = v end})
    TabESP:CreateToggle({Name = "Enable Name ESP", CurrentValue = false, Callback = function(v) State.ESP_NameEnabled = v end})
end
