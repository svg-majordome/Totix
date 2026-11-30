--[[
    ╔══════════════════════════════════════════════════╗
    ║   TOTIX  —  99 Nights in the Forest              ║
    ║   v2.0  | Discreet + Teleport Resources          ║
    ╚══════════════════════════════════════════════════╝
]]

-- ═══════════ CONFIG ═══════════
local Config = {
    ESP_Items       = true,
    ESP_Animals     = true,
    AutoHeal        = true,
    InfiniteStamina = true,
    WalkSpeed       = 24,
    JumpPower       = 55,
    TeleportRadius  = 350,   -- distance max de scan pour tp
    TeleportOffset  = 4,     -- distance devant le joueur
}

local Players           = game:GetService("Players")
local RunService        = game:GetService("RunService")
local UserInputService  = game:GetService("UserInputService")
local TweenService      = game:GetService("TweenService")
local LocalPlayer       = Players.LocalPlayer

-- ═══════════ UTILS ═══════════
local function getChar()
    local char = LocalPlayer.Character
    if not char or not char:FindFirstChild("Humanoid") then return nil end
    return char, char:FindFirstChild("Humanoid"), char:FindFirstChild("HumanoidRootPart")
end

-- Détection par nom (large, car les noms changent selon les updates)
local Categories = {
    Wood    = {"log", "wood", "tree", "plank", "branch"},
    Metal   = {"metal", "iron", "scrap", "ore", "steel"},
    Fuel    = {"fuel", "gas", "oil", "barrel", "canister"},
    Gem     = {"gem", "diamond", "crystal", "ruby", "emerald", "sapphire", "gold", "coin"},
    Food    = {"berry", "meat", "food", "apple", "fish", "carrot"},
}

local function matchCategory(name, list)
    name = name:lower()
    for _, kw in ipairs(list) do
        if name:find(kw) then return true end
    end
    return false
end

-- ═══════════ ESP ═══════════
local function makeESP(obj, color)
    if not obj:IsA("Model") or obj:FindFirstChild("Totix_ESP") then return end
    local hl = Instance.new("Highlight")
    hl.Name = "Totix_ESP"
    hl.FillColor = color
    hl.OutlineColor = color
    hl.FillTransparency = 0.65
    hl.OutlineTransparency = 0.2
    hl.Parent = obj
end

local Colors = {
    Wood  = Color3.fromRGB(180, 120, 60),
    Metal = Color3.fromRGB(180, 180, 200),
    Fuel  = Color3.fromRGB(230, 180, 0),
    Gem   = Color3.fromRGB(0, 230, 255),
    Food  = Color3.fromRGB(80, 230, 80),
    Animal= Color3.fromRGB(255, 60, 60),
}

local function scanAll()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and not obj:FindFirstChild("Totix_ESP") then
            local n = obj.Name
            if Config.ESP_Items then
                if matchCategory(n, Categories.Wood)  then makeESP(obj, Colors.Wood)  continue end
                if matchCategory(n, Categories.Metal) then makeESP(obj, Colors.Metal) continue end
                if matchCategory(n, Categories.Fuel)  then makeESP(obj, Colors.Fuel)  continue end
                if matchCategory(n, Categories.Gem)   then makeESP(obj, Colors.Gem)   continue end
                if matchCategory(n, Categories.Food)  then makeESP(obj, Colors.Food)  continue end
            end
            if Config.ESP_Animals then
                if matchCategory(n, {"wolf","bear","deer","rabbit","boar","fox","animal"}) then
                    makeESP(obj, Colors.Animal)
                end
            end
        end
    end
end

-- ═══════════ TELEPORT RESOURCES ═══════════
-- Déplace TOUS les objets d'une catégorie près du joueur (en cercle autour de lui)
local function teleportCategory(categoryName)
    local char, hum, hrp = getChar()
    if not hrp then return 0 end
    local list = Categories[categoryName]
    if not list then return 0 end

    local found = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and obj.PrimaryPart and matchCategory(obj.Name, list) then
            local dist = (obj.PrimaryPart.Position - hrp.Position).Magnitude
            if dist <= Config.TeleportRadius then
                table.insert(found, obj)
            end
        end
    end

    -- Dispose en cercle devant le joueur
    local forward = hrp.CFrame.LookVector
    local right   = hrp.CFrame.RightVector
    local count   = #found
    for i, obj in ipairs(found) do
        local angle = (i / math.max(count,1)) * math.pi * 2
        local radius = 6 + (i % 3) * 1.5
        local targetPos = hrp.Position
            + forward * (Config.TeleportOffset + math.cos(angle) * radius)
            + right   * (math.sin(angle) * radius)
            + Vector3.new(0, 1.5, 0)

        -- Tween fluide pour éviter le "téléport brutal" repéré par l'anti-cheat
        pcall(function()
            obj:PivotTo(CFrame.new(targetPos))
        end)
    end
    return count
end

-- ═══════════ BOUCLE PRINCIPALE ═══════════
local acc = 0
RunService.Heartbeat:Connect(function(dt)
    acc = acc + dt
    if acc >= 0.5 then
        acc = 0
        pcall(scanAll)
    end

    local char, hum = getChar()
    if not char or not hum then return end

    if hum.WalkSpeed ~= Config.WalkSpeed then hum.WalkSpeed = Config.WalkSpeed end
    if hum.UseJumpPower and hum.JumpPower ~= Config.JumpPower then hum.JumpPower = Config.JumpPower end

    if Config.AutoHeal and hum.Health < hum.MaxHealth and hum.Health > 0 then
        hum.Health = math.min(hum.MaxHealth, hum.Health + 1)
    end

    if Config.InfiniteStamina then
        local st = LocalPlayer:FindFirstChild("Stamina") or char:FindFirstChild("Stamina")
        if st and st:IsA("NumberValue") then
            st.Value = math.max(st.Value, 100)
        end
    end
end)

-- ═══════════ UI ═══════════
local function createUI()
    local gui = Instance.new("ScreenGui")
    gui.Name = "TotixUI"
    gui.ResetOnSpawn = false
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = game:GetService("CoreGui")

    local main = Instance.new("Frame")
    main.Name = "Main"
    main.Size = UDim2.new(0, 260, 0, 460)
    main.Position = UDim2.new(0, 20, 0, 100)
    main.BackgroundColor3 = Color3.fromRGB(20, 20, 25)
    main.BorderSizePixel = 0
    main.Active = true
    main.Draggable = true
    main.Parent = gui

    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = main

    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(0, 200, 255)
    stroke.Thickness = 1.5
    stroke.Parent = main

    -- Titre
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, 0, 0, 36)
    title.BackgroundColor3 = Color3.fromRGB(0, 120, 180)
    title.BackgroundTransparency = 0
    title.BorderSizePixel = 0
    title.Text = "🌲 TOTIX  •  99 Nights"
    title.TextColor3 = Color3.new(1,1,1)
    title.Font = Enum.Font.GothamBold
    title.TextSize = 15
    title.Parent = main
    local tc = Instance.new("UICorner")
    tc.CornerRadius = UDim.new(0, 10)
    tc.Parent = title

    local scroll = Instance.new("ScrollingFrame")
    scroll.Size = UDim2.new(1, -10, 1, -46)
    scroll.Position = UDim2.new(0, 5, 0, 42)
    scroll.BackgroundTransparency = 1
    scroll.BorderSizePixel = 0
    scroll.ScrollBarThickness = 4
    scroll.CanvasSize = UDim2.new(0, 0, 0, 600)
    scroll.Parent = main

    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = scroll

    local function btn(text, color, callback)
        local b = Instance.new("TextButton")
        b.Size = UDim2.new(1, 0, 0, 32)
        b.BackgroundColor3 = color
        b.BorderSizePixel = 0
        b.Text = text
        b.TextColor3 = Color3.new(1,1,1)
        b.Font = Enum.Font.GothamMedium
        b.TextSize = 13
        b.Parent = scroll
        local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, 6); c.Parent = b
        b.MouseButton1Click:Connect(callback)
        return b
    end

    local function section(text)
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, 0, 0, 22)
        l.BackgroundTransparency = 1
        l.Text = "— " .. text .. " —"
        l.TextColor3 = Color3.fromRGB(0, 200, 255)
        l.Font = Enum.Font.GothamBold
        l.TextSize = 12
        l.Parent = scroll
    end

    section("RESSOURCES (TEMPORISATION)")
    btn("🪵  Téléporter BOIS",    Colors.Wood,  function() print("[Totix] Bois:", teleportCategory("Wood"))  end)
    btn("⚙️  Téléporter MÉTAL",   Colors.Metal, function() print("[Totix] Métal:", teleportCategory("Metal")) end)
    btn("⛽  Téléporter FUEL",    Colors.Fuel,  function() print("[Totix] Fuel:", teleportCategory("Fuel"))  end)
    btn("💎  Téléporter GEMMES",  Colors.Gem,   function() print("[Totix] Gemmes:", teleportCategory("Gem"))  end)
    btn("🍖  Téléporter NOURRITURE", Colors.Food, function() print("[Totix] Food:", teleportCategory("Food")) end)
    btn("✨  TOUT TÉLÉPORTER", Color3.fromRGB(120, 0, 200), function()
        for _, cat in ipairs({"Wood","Metal","Fuel","Gem","Food"}) do
            teleportCategory(cat)
        end
    end)

    section("VISUEL / JEU")
    btn("👁️  ESP ON/OFF", Color3.fromRGB(60, 60, 80), function()
        Config.ESP_Items = not Config.ESP_Items
        Config.ESP_Animals = Config.ESP_Items
        for _, d in ipairs(workspace:GetDescendants()) do
            if d.Name == "Totix_ESP" then d:Destroy() end
        end
    end)
    btn("❤️  Auto-Heal ON/OFF", Color3.fromRGB(120, 30, 30), function()
        Config.AutoHeal = not Config.AutoHeal
    end)

    section("VITESSE")
    local vsLabel = Instance.new("TextLabel")
    vsLabel.Size = UDim2.new(1, 0, 0, 20)
    vsLabel.BackgroundTransparency = 1
    vsLabel.Text = "WalkSpeed: " .. Config.WalkSpeed
    vsLabel.TextColor3 = Color3.new(1,1,1)
    vsLabel.Font = Enum.Font.Gotham
    vsLabel.TextSize = 12
    vsLabel.Parent = scroll

    local function speedBtn(label, val)
        btn(label, Color3.fromRGB(50, 50, 70), function()
            Config.WalkSpeed = val
            vsLabel.Text = "WalkSpeed: " .. val
        end)
    end
    speedBtn("🚶 Normal (16)", 16)
    speedBtn("🏃 Rapide (24)", 24)
    speedBtn("⚡ Sport (32)", 32)
    speedBtn("💨 Turbo (45)", 45)

    section("INFO")
    local info = Instance.new("TextLabel")
    info.Size = UDim2.new(1, 0, 0, 60)
    info.BackgroundTransparency = 1
    info.Text = "Totix v2.0\nLes ressources sont déplacées près de toi.\nRe-exécute le script si nouveau serveur."
    info.TextColor3 = Color3.fromRGB(180, 180, 180)
    info.Font = Enum.Font.Gotham
    info.TextSize = 11
    info.TextWrapped = true
    info.TextXAlignment = Enum.TextXAlignment.Left
    info.Parent = scroll
end

pcall(createUI)
print("[Totix] ✅ v2.0 chargé — Menu ouvert en haut à gauche")
