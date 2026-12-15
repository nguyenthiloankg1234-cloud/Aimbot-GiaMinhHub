-- [Gia-Minh-Hub - Advanced Control (ESP Expansion)]
local genv = (typeof(getgenv) == "function" and getgenv()) or _G
if genv.AsiaEpex_Cleanup then pcall(genv.AsiaEpex_Cleanup) end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local GuiService = game:GetService("GuiService")
local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local State = { 
    AimEnabled = false, AimRange = 50, POVSize = 100, 
    WallCheck = false, ShowPOV = false,
    BoxESP = false, HighlightESP = false
}

-- Registry cho ESP
local BoxESP_Drawings = {}
local Highlights = {}

genv.AsiaEpex_Cleanup = function()
    for _, obj in pairs(BoxESP_Drawings) do pcall(function() obj:Remove() end) end
    for _, h in pairs(Highlights) do pcall(function() h:Destroy() end) end
    BoxESP_Drawings = {}
    Highlights = {}
    genv.AsiaEpex_Cleanup = nil
end

-- Hàm tạo Box ESP
local function CreateBox(p)
    local box = Drawing.new("Square")
    box.Thickness = 1.5; box.Filled = false; box.Color = Color3.fromRGB(255, 255, 255)
    box.Visible = false
    BoxESP_Drawings[p] = box
end

-- Vòng lặp Render (Logic ESP & POV)
RunService.RenderStepped:Connect(function()
    local inset = GuiService:GetGuiInset()
    local viewportSize = Camera.ViewportSize
    local screenCenter = Vector2.new(viewportSize.X / 2, (viewportSize.Y - inset.Y) / 2 + inset.Y)

    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer or not p.Character or not p.Character:FindFirstChild("HumanoidRootPart") then continue end
        
        -- 1. Highlight ESP (Ảnh 1)
        if State.HighlightESP then
            if not Highlights[p] then
                local h = Instance.new("Highlight", p.Character)
                h.FillTransparency = 1
                h.OutlineTransparency = 0
                h.OutlineColor = Color3.fromRGB(255, 0, 0)
                Highlights[p] = h
            end
            Highlights[p].Enabled = true
        else
            if Highlights[p] then Highlights[p].Enabled = false end
        end

        -- 2. Box ESP (Ảnh 2)
        if State.BoxESP then
            if not BoxESP_Drawings[p] then CreateBox(p) end
            local box = BoxESP_Drawings[p]
            local pos, onScreen = Camera:WorldToViewportPoint(p.Character.HumanoidRootPart.Position)
            if onScreen then
                box.Size = Vector2.new(100, 150) -- Tạm thời chỉnh cố định, có thể tính theo Scale
                box.Position = Vector2.new(pos.X - 50, pos.Y - 75)
                box.Visible = true
            else
                box.Visible = false
            end
        else
            if BoxESP_Drawings[p] then BoxESP_Drawings[p].Visible = false end
        end
    end
end)

-- [UI BUILDER]
local success, Rayfield = pcall(function() return loadstring(game:HttpGet("https://sirius.menu/rayfield"))() end)
if success then
    local Window = Rayfield:CreateWindow({Name = "Gia-Minh-Hub", LoadingTitle = "Gia-Minh-Hub", LoadingSubtitle = "Advanced Control"})
    local TabESP = Window:CreateTab("Visuals", "eye")
    TabESP:CreateToggle({Name = "Highlight ESP (Viền)", CurrentValue = false, Callback = function(v) State.HighlightESP = v end})
    TabESP:CreateToggle({Name = "Box ESP (Hộp)", CurrentValue = false, Callback = function(v) State.BoxESP = v end})
    
    local TabCombat = Window:CreateTab("Combat", "crosshair")
    TabCombat:CreateToggle({Name = "Aimbot Enable", CurrentValue = false, Callback = function(v) State.AimEnabled = v end})
end
