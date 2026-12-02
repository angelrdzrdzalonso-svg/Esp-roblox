-- esp.lua
-- Roblox Studio LocalScript for YOUR OWN experience.
-- Place this LocalScript in StarterPlayer > StarterPlayerScripts.
--
-- Tag collectible objects with "Pickup" and NPC/enemy Models with "Mob"
-- using the Tag Editor (View > Tag Editor).
--
-- Controls:
--   P = toggle pickup ESP
--   M = toggle mob ESP

local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local PICKUP_TAG = "Pickup"
local MOB_TAG = "Mob"

local pickupEnabled = true
local mobEnabled = true

local COLORS = {
    Pickup = Color3.fromRGB(60, 230, 110),
    Mob = Color3.fromRGB(255, 75, 75),
}

local tracked = {}

local function getAdornee(instance)
    if instance:IsA("BasePart") then
        return instance
    end

    if instance:IsA("Model") then
        return instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart", true)
    end

    return instance:FindFirstChildWhichIsA("BasePart", true)
end

local function getDisplayName(instance)
    return instance:GetAttribute("DisplayName") or instance.Name
end

local function removeESP(instance)
    local data = tracked[instance]
    if not data then
        return
    end

    if data.highlight then
        data.highlight:Destroy()
    end
    if data.billboard then
        data.billboard:Destroy()
    end

    tracked[instance] = nil
end

local function addESP(instance, kind)
    if tracked[instance] then
        tracked[instance].kind = kind
        return
    end

    local adornee = getAdornee(instance)
    if not adornee then
        return
    end

    local color = COLORS[kind]

    local highlight = Instance.new("Highlight")
    highlight.Name = "LocalESP_Highlight"
    highlight.Adornee = instance
    highlight.FillColor = color
    highlight.OutlineColor = color
    highlight.FillTransparency = 0.72
    highlight.OutlineTransparency = 0
    highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    highlight.Parent = instance

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "LocalESP_Label"
    billboard.Adornee = adornee
    billboard.Size = UDim2.fromOffset(180, 42)
    billboard.StudsOffset = Vector3.new(0, 2.8, 0)
    billboard.AlwaysOnTop = true
    billboard.Parent = playerGui

    local label = Instance.new("TextLabel")
    label.BackgroundTransparency = 1
    label.Size = UDim2.fromScale(1, 1)
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.TextColor3 = color
    label.TextStrokeTransparency = 0.25
    label.Text = getDisplayName(instance)
    label.Parent = billboard

    tracked[instance] = {
        kind = kind,
        highlight = highlight,
        billboard = billboard,
        label = label,
        adornee = adornee,
    }
end

local function refreshKind(tag, kind, enabled)
    for _, instance in ipairs(CollectionService:GetTagged(tag)) do
        if enabled and instance:IsDescendantOf(workspace) then
            addESP(instance, kind)
        elseif tracked[instance] then
            removeESP(instance)
        end
    end

    if not enabled then
        for instance, data in pairs(tracked) do
            if data.kind == kind then
                removeESP(instance)
            end
        end
    end
end

local function refreshAll()
    refreshKind(PICKUP_TAG, "Pickup", pickupEnabled)
    refreshKind(MOB_TAG, "Mob", mobEnabled)
end

-- Small on-screen control panel
local gui = Instance.new("ScreenGui")
gui.Name = "LocalESPControls"
gui.ResetOnSpawn = false
gui.Parent = playerGui

local panel = Instance.new("Frame")
panel.Size = UDim2.fromOffset(190, 94)
panel.Position = UDim2.new(0, 16, 0.5, -47)
panel.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
panel.BackgroundTransparency = 0.12
panel.BorderSizePixel = 0
panel.Parent = gui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 8)
corner.Parent = panel

local function makeButton(text, y, color, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(1, -16, 0, 32)
    button.Position = UDim2.fromOffset(8, y)
    button.BackgroundColor3 = color
    button.TextColor3 = Color3.new(1, 1, 1)
    button.Font = Enum.Font.GothamBold
    button.TextSize = 13
    button.Text = text
    button.BorderSizePixel = 0
    button.Parent = panel

    local buttonCorner = Instance.new("UICorner")
    buttonCorner.CornerRadius = UDim.new(0, 6)
    buttonCorner.Parent = button

    button.Activated:Connect(callback)
    return button
end

local pickupButton
local mobButton

local function updateButtons()
    pickupButton.Text = "Objects ESP: " .. (pickupEnabled and "ON" or "OFF") .. "  [P]"
    mobButton.Text = "Mobs ESP: " .. (mobEnabled and "ON" or "OFF") .. "  [M]"
    pickupButton.BackgroundColor3 = pickupEnabled and COLORS.Pickup or Color3.fromRGB(75, 75, 85)
    mobButton.BackgroundColor3 = mobEnabled and COLORS.Mob or Color3.fromRGB(75, 75, 85)
end

pickupButton = makeButton("Objects ESP: ON [P]", 8, COLORS.Pickup, function()
    pickupEnabled = not pickupEnabled
    refreshAll()
    updateButtons()
end)

mobButton = makeButton("Mobs ESP: ON [M]", 50, COLORS.Mob, function()
    mobEnabled = not mobEnabled
    refreshAll()
    updateButtons()
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then
        return
    end

    if input.KeyCode == Enum.KeyCode.P then
        pickupEnabled = not pickupEnabled
        refreshAll()
        updateButtons()
    elseif input.KeyCode == Enum.KeyCode.M then
        mobEnabled = not mobEnabled
        refreshAll()
        updateButtons()
    end
end)

-- Keep labels and distances updated.
RunService.RenderStepped:Connect(function()
    local character = player.Character
    local root = character and character:FindFirstChild("HumanoidRootPart")
    if not root then
        return
    end

    for instance, data in pairs(tracked) do
        if not instance:IsDescendantOf(workspace) then
            removeESP(instance)
        else
            local adornee = getAdornee(instance)
            if adornee then
                data.adornee = adornee
                data.billboard.Adornee = adornee
                local distance = (root.Position - adornee.Position).Magnitude
                data.label.Text = string.format("%s  •  %d studs", getDisplayName(instance), math.floor(distance + 0.5))
            end
        end
    end
end)

-- React to tagged objects added/removed while the game is running.
CollectionService:GetInstanceAddedSignal(PICKUP_TAG):Connect(refreshAll)
CollectionService:GetInstanceAddedSignal(MOB_TAG):Connect(refreshAll)
CollectionService:GetInstanceRemovedSignal(PICKUP_TAG):Connect(function(instance)
    local data = tracked[instance]
    if data and data.kind == "Pickup" then
        removeESP(instance)
    end
end)
CollectionService:GetInstanceRemovedSignal(MOB_TAG):Connect(function(instance)
    local data = tracked[instance]
    if data and data.kind == "Mob" then
        removeESP(instance)
    end
end)

refreshAll()
updateButtons()
