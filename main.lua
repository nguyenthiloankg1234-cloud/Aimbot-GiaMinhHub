-- [Gia-Minh-Hub - Advanced Control]
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.AsiaEpex_Cleanup then pcall(genv.AsiaEpex_Cleanup) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local State = { 
    AimEnabled = false, 
    AimRange = 50, -- Phạm vi khóa mục tiêu
    POVSize = 100, -- Kích thước vòng tròn hiển thị
    WallCheck = false,
    ShowPOV = false, 
    ESP_Enabled = false, 
    ESP_DotSize = 6 
}
local ESP_Dots = {} 
local povCircle = Drawing.new("Circle")
povCircle.Thickness = 1.5; povCircle.Filled = false; povCircle.Color = Color3.fromRGB(255, 255, 255)

genv.AsiaEpex_Cleanup = function()
    pcall(function() povCircle:Remove() end)
    for p, dot in pairs(ESP_Dots) do pcall(function() dot:Remove() end) end
    ESP_Dots = {}
    genv.AsiaEpex_Cleanup = nil
end

RunService.RenderStepped:Connect(function()
    local screenCenter = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    
    -- [POV CIRCLE LOGIC]
    povCircle.Position = screenCenter
    povCircle.Radius = State.POVSize
    povCircle.Visible = State.ShowPOV

    -- [AIMBOT - RANGE & WALLCHECK LOGIC]
    if State.AimEnabled then
        local target = nil
        local closestMag = State.AimRange 
        
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                local headPart = p.Character.Head
                local headPos = headPart.Position
                
                -- WallCheck: Kiểm tra vật cản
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

    -- [ESP DOT]
    if State.ESP_Enabled then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character and p.Character:FindFirstChild("Head") then
                if not ESP_Dots[p] then
                    local d = Drawing.new("Circle")
                    d.Filled = true; d.Color = Color3.fromRGB(255, 255, 255)
                    ESP_Dots[p] = d
                end
                local dot = ESP_Dots[p]
                dot.Radius = State.ESP_DotSize
                local pos, onScreen = Camera:WorldToViewportPoint(p.Character.Head.Position)
                dot.Visible = onScreen
                if dot.Visible then dot.Position = Vector2.new(pos.X, pos.Y) end
            elseif ESP_Dots[p] then
                pcall(function() ESP_Dots[p]:Remove() end)
                ESP_Dots[p] = nil
            end
        end
    else
        for _, dot in pairs(ESP_Dots) do dot.Visible = false end
    end
end)

-- [UI BUILDER]
local success, Rayfield = pcall(function() return loadstring(game:HttpGet("https://sirius.menu/rayfield"))() end)
if success then
    local Window = Rayfield:CreateWindow({Name = "Gia-Minh-Hub", LoadingTitle = "Gia-Minh-Hub", LoadingSubtitle = "Advanced Control"})
    
    local TabAim = Window:CreateTab("Combat", "crosshair")
    TabAim:CreateToggle({Name = "Aimbot Enable", CurrentValue = false, Callback = function(v) State.AimEnabled = v end})
    TabAim:CreateToggle({Name = "Wall Check", CurrentValue = false, Callback = function(v) State.WallCheck = v end})
    TabAim:CreateSlider({Name = "Aim Range", Range = {0, 500}, Increment = 5, CurrentValue = 50, Callback = function(v) State.AimRange = v end})
    
    local TabPOV = Window:CreateTab("POV Settings", "circle")
    TabPOV:CreateToggle({Name = "Show POV", CurrentValue = false, Callback = function(v) State.ShowPOV = v end})
    TabPOV:CreateSlider({Name = "POV Size", Range = {0, 500}, Increment = 5, CurrentValue = 100, Callback = function(v) State.POVSize = v end})
    
    local TabESP = Window:CreateTab("Visuals", "eye")
    TabESP:CreateToggle({Name = "Enable Dot ESP", CurrentValue = false, Callback = function(v) State.ESP_Enabled = v end})
    TabESP:CreateSlider({Name = "Dot Size", Range = {2, 15}, Increment = 1, CurrentValue = 6, Callback = function(v) State.ESP_DotSize = v end})
end
