-- [Gia-Minh-Hub - Ultimate Universal Control (Dynamic POV-Linked AimRange)]
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.AsiaEpex_Cleanup then pcall(genv.AsiaEpex_Cleanup) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local State = { 
    AimEnabled = false, 
    POVSize = 100,       -- Bán kính vòng tròn POV
    POV_OffsetX = 0,     -- Tinh chỉnh ngang tâm
    POV_OffsetY = 0,     -- Tinh chỉnh dọc tâm
    WallCheck = false,
    ShowPOV = false, 
    ESP_Enabled = false, 
    ESP_DotSize = 6,
    ESP_NameEnabled = false,
    HighlightESP = false, 
    BoxESP = false         
}

local ESP_Dots = {} 
local ESP_Names = {}
local ESP_Boxes = {}
local Highlights = {}

local povCircle = Drawing.new("Circle")
povCircle.Thickness = 1.5 
povCircle.Filled = false 
povCircle.Color = Color3.fromRGB(255, 255, 255)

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

local function GetTargetModel(p)
    if not p.Character then return nil end
    local humanoid = p.Character:FindFirstChildOfClass("Humanoid")
    if humanoid and humanoid.SeatPart then
        local seat = humanoid.SeatPart
        local model = seat:FindFirstAncestorOfClass("Model")
        if model and model ~= workspace then
            return model
        end
    end
    return p.Character
end

RunService.RenderStepped:Connect(function()
    local inset = GuiService:GetGuiInset()
    local viewportSize = Camera.ViewportSize
    
    local baseCenter = Vector2.new(viewportSize.X / 2, (viewportSize.Y - inset.Y) / 2 + inset.Y)
    local screenCenter = baseCenter + Vector2.new(State.POV_OffsetX, State.POV_OffsetY)
    
    -- [POV CIRCLE LOGIC]
    povCircle.Position = screenCenter
    povCircle.Radius = State.POVSize
    povCircle.Visible = State.ShowPOV

    -- [AIMBOT LOGIC - TỰ ĐỘNG MỞ RỘNG THEO KÍCH THƯỚC POV]
    if State.AimEnabled then
        local target = nil
        -- Lấy trực tiếp bán kính POV làm phạm vi aim (đảm bảo ai trong vòng tròn POV đều bị aim)
        local closestMag = State.POVSize 
        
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

    -- [PLAYERS ESP & HIGHLIGHT LOOP]
    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer or not p.Character or not p.Character:FindFirstChild("Head") or not p.Character:FindFirstChild("HumanoidRootPart") then
            if ESP_Dots[p] then ESP_Dots[p].Visible = false end
            if ESP_Names[p] then ESP_Names[p].Visible = false end
            if ESP_Boxes[p] then ESP_Boxes[p].Visible = false end
            if Highlights[p] then Highlights[p].Enabled = false end
            continue
        end

        local character = p.Character
        local head = character.Head
        local rootPart = character.HumanoidRootPart

        -- 1. HIGHLIGHT ESP
        if State.HighlightESP then
            local targetModel = GetTargetModel(p)
            if targetModel then
                if Highlights[p] and Highlights[p].Parent ~= targetModel then
                    Highlights[p]:Destroy()
                    Highlights[p] = nil
                end
                
                if not Highlights[p] then
                    local h = Instance.new("Highlight")
                    h.FillTransparency = 1
                    h.OutlineTransparency = 0
                    h.OutlineColor = Color3.fromRGB(255, 0, 0)
                    h.Parent = targetModel
                    Highlights[p] = h
                end
                Highlights[p].Enabled = true
            end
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

        -- 4. BOX ESP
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
    
    local TabPOV = Window:CreateTab("POV Settings", "circle")
    TabPOV:CreateToggle({Name = "Show POV", CurrentValue = false, Callback = function(v) State.ShowPOV = v end})
    TabPOV:CreateSlider({Name = "POV Size (Tự động mở rộng Aim)", Range = {10, 400}, Increment = 5, CurrentValue = 100, Callback = function(v) State.POVSize = v end})
    TabPOV:CreateSlider({Name = "POV Offset X (Ngang)", Range = {-200, 200}, Increment = 2, CurrentValue = 0, Callback = function(v) State.POV_OffsetX = v end})
    TabPOV:CreateSlider({Name = "POV Offset Y (Dọc)", Range = {-200, 200}, Increment = 2, CurrentValue = 0, Callback = function(v) State.POV_OffsetY = v end})
    
    local TabESP = Window:CreateTab("Visuals", "eye")
    TabESP:CreateToggle({Name = "Universal Highlight (Viền Mọi Trạng Thái)", CurrentValue = false, Callback = function(v) State.HighlightESP = v end})
    TabESP:CreateToggle({Name = "Box ESP (Hộp)", CurrentValue = false, Callback = function(v) State.BoxESP = v end})
    TabESP:CreateToggle({Name = "Enable Dot ESP", CurrentValue = false, Callback = function(v) State.ESP_Enabled = v end})
    TabESP:CreateSlider({Name = "Dot Size", Range = {2, 15}, Increment = 1, CurrentValue = 6, Callback = function(v) State.ESP_DotSize = v end})
    TabESP:CreateToggle({Name = "Enable Name ESP", CurrentValue = false, Callback = function(v) State.ESP_NameEnabled = v end})
end
