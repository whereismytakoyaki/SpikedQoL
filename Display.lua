local addonName, addon = ...

----------------------------------------------------------------------
-- Counter Frame
----------------------------------------------------------------------
local counterFrame = CreateFrame("Frame", "SpikedQoLCounterFrame", UIParent, "BackdropTemplate")
counterFrame:SetSize(80, 40)
counterFrame:SetFrameStrata("MEDIUM")
counterFrame:SetFrameLevel(10)
counterFrame:SetClampedToScreen(true)
counterFrame:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 12,
    insets = { left = 2, right = 2, top = 2, bottom = 2 },
})
counterFrame:SetBackdropColor(0, 0, 0, 0.7)
counterFrame:SetBackdropBorderColor(0.3, 0.3, 0.3, 0.8)

-- Count text (large)
local countText = counterFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
countText:SetPoint("CENTER", counterFrame, "CENTER", 0, 4)
countText:SetText("0")

-- Range label (small)
local rangeText = counterFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
rangeText:SetPoint("BOTTOM", counterFrame, "BOTTOM", 0, 4)
rangeText:SetTextColor(0.7, 0.7, 0.7)
rangeText:SetText("40yd")

-- Color the count based on thresholds
local function UpdateCountColor(count)
    if count == 0 then
        countText:SetTextColor(0.6, 0.6, 0.6)
    elseif count <= 3 then
        countText:SetTextColor(1, 1, 0)
    else
        countText:SetTextColor(1, 0.2, 0.2)
    end
end

-- Update display when count changes
addon:RegisterCallback("countUpdated", function(count)
    countText:SetText(tostring(count))
    UpdateCountColor(count)
end)

-- Update range label when range changes
addon:RegisterCallback("range", function(value)
    rangeText:SetText(value .. "yd")
end)

-- Tooltip
counterFrame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine("SpikedQoL Enemy Counter", 0, 0.8, 1)
    GameTooltip:AddLine(" ")
    GameTooltip:AddDoubleLine("Enemies in range:", tostring(addon.enemyCount), 1, 1, 1, 1, 1, 0)
    GameTooltip:AddDoubleLine("Range:", addon:GetSetting("range") .. " yards", 1, 1, 1, 1, 1, 1)
    local filterLabel = addon:GetSetting("filterMode") == "combat" and "In-Combat Only" or "All Enemies"
    GameTooltip:AddDoubleLine("Filter:", filterLabel, 1, 1, 1, 1, 1, 1)
    GameTooltip:AddLine(" ")
    if not addon:GetSetting("frameLocked") then
        GameTooltip:AddLine("Left-click drag to move", 0.5, 0.5, 0.5)
    end
    GameTooltip:AddLine("Type /sqol for options", 0.5, 0.5, 0.5)
    GameTooltip:Show()
end)
counterFrame:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- Dragging
local function SetupDragging(locked)
    if locked then
        counterFrame:SetMovable(false)
        counterFrame:EnableMouse(false)
        counterFrame:RegisterForDrag()
    else
        counterFrame:SetMovable(true)
        counterFrame:EnableMouse(true)
        counterFrame:RegisterForDrag("LeftButton")
    end
end

counterFrame:SetScript("OnDragStart", function(self)
    if not addon:GetSetting("frameLocked") then
        self:StartMoving()
    end
end)

counterFrame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint(1)
    addon:SetSetting("framePoint", { point = point, relPoint = relPoint, x = x, y = y })
end)

addon:RegisterCallback("frameLocked", function(value)
    SetupDragging(value)
end)

-- Position the frame from saved settings
local function ApplyFramePosition()
    local fp = addon:GetSetting("framePoint")
    if fp then
        counterFrame:ClearAllPoints()
        counterFrame:SetPoint(fp.point, UIParent, fp.relPoint, fp.x, fp.y)
    end
end

addon:RegisterCallback("framePoint", function()
    ApplyFramePosition()
end)

-- Show/hide based on enabled
addon:RegisterCallback("enabled", function(value)
    if value then
        counterFrame:Show()
    else
        counterFrame:Hide()
    end
end)

----------------------------------------------------------------------
-- Options Panel
----------------------------------------------------------------------
local optionsFrame = CreateFrame("Frame", "SpikedQoLOptionsFrame", UIParent, "BackdropTemplate")
optionsFrame:SetSize(300, 300)
optionsFrame:SetPoint("CENTER")
optionsFrame:SetFrameStrata("DIALOG")
optionsFrame:SetFrameLevel(100)
optionsFrame:SetMovable(true)
optionsFrame:EnableMouse(true)
optionsFrame:RegisterForDrag("LeftButton")
optionsFrame:SetScript("OnDragStart", optionsFrame.StartMoving)
optionsFrame:SetScript("OnDragStop", optionsFrame.StopMovingOrSizing)
optionsFrame:SetClampedToScreen(true)
optionsFrame:SetBackdrop({
    bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    edgeSize = 16,
    insets = { left = 4, right = 4, top = 4, bottom = 4 },
})
optionsFrame:SetBackdropColor(0.05, 0.05, 0.05, 0.95)
optionsFrame:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
optionsFrame:Hide()

-- Title
local title = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", optionsFrame, "TOP", 0, -12)
title:SetText("SpikedQoL Options")
title:SetTextColor(0, 0.8, 1)

-- Close button
local closeBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", optionsFrame, "TOPRIGHT", -2, -2)
closeBtn:SetScript("OnClick", function() optionsFrame:Hide() end)

-- Helper: create a checkbox
local function CreateCheckbox(parent, x, y, label, settingKey)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    cb.text = cb.text or cb:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    cb.text:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    cb.text:SetText(label)
    cb:SetScript("OnClick", function(self)
        addon:SetSetting(settingKey, self:GetChecked())
    end)
    cb.settingKey = settingKey
    return cb
end

-- Enable checkbox
local enableCB = CreateCheckbox(optionsFrame, 20, -44, "Enable Enemy Counter", "enabled")

-- Lock frame checkbox
local lockCB = CreateCheckbox(optionsFrame, 20, -72, "Lock Frame Position", "frameLocked")

-- Range label
local rangeLbl = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
rangeLbl:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24, -108)
rangeLbl:SetText("Detection Range:")

-- Range buttons
local rangeContainer = CreateFrame("Frame", nil, optionsFrame)
rangeContainer:SetSize(260, 60)
rangeContainer:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 20, -124)

local rangeButtons = {}
local ranges = addon:GetValidRanges()
local cols = 5
local btnW, btnH = 48, 24
local spacing = 4

for i, yards in ipairs(ranges) do
    local row = math.floor((i - 1) / cols)
    local col = (i - 1) % cols
    local btn = CreateFrame("Button", nil, rangeContainer, "UIPanelButtonTemplate")
    btn:SetSize(btnW, btnH)
    btn:SetPoint("TOPLEFT", rangeContainer, "TOPLEFT", col * (btnW + spacing), -row * (btnH + spacing))
    btn:SetText(yards .. "yd")
    btn.yards = yards
    btn:SetScript("OnClick", function()
        addon:SetSetting("range", yards)
        -- Update button highlights
        for _, b in ipairs(rangeButtons) do
            if b.yards == yards then
                b:SetNormalFontObject("GameFontHighlight")
            else
                b:SetNormalFontObject("GameFontNormal")
            end
        end
    end)
    rangeButtons[#rangeButtons + 1] = btn
end

-- Filter mode label
local filterLbl = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
filterLbl:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24, -196)
filterLbl:SetText("Filter Mode:")

-- Filter buttons
local filterAllBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
filterAllBtn:SetSize(120, 26)
filterAllBtn:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24, -214)
filterAllBtn:SetText("All Enemies")
filterAllBtn:SetScript("OnClick", function()
    addon:SetSetting("filterMode", "all")
    filterAllBtn:SetNormalFontObject("GameFontHighlight")
    local filterCombatBtn = _G["SpikedQoLFilterCombatBtn"]
    if filterCombatBtn then filterCombatBtn:SetNormalFontObject("GameFontNormal") end
end)

local filterCombatBtn = CreateFrame("Button", "SpikedQoLFilterCombatBtn", optionsFrame, "UIPanelButtonTemplate")
filterCombatBtn:SetSize(120, 26)
filterCombatBtn:SetPoint("LEFT", filterAllBtn, "RIGHT", spacing, 0)
filterCombatBtn:SetText("In-Combat Only")
filterCombatBtn:SetScript("OnClick", function()
    addon:SetSetting("filterMode", "combat")
    filterCombatBtn:SetNormalFontObject("GameFontHighlight")
    filterAllBtn:SetNormalFontObject("GameFontNormal")
end)

-- Reset position button
local resetBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
resetBtn:SetSize(260, 28)
resetBtn:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 20, -258)
resetBtn:SetText("Reset Frame Position")
resetBtn:SetScript("OnClick", function()
    addon:SetSetting("framePoint", { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 })
    print("|cff00ccffSpikedQoL|r: Frame position reset")
end)

-- Refresh UI state when options panel is shown
local function RefreshOptionsUI()
    enableCB:SetChecked(addon:GetSetting("enabled"))
    lockCB:SetChecked(addon:GetSetting("frameLocked"))

    local currentRange = addon:GetSetting("range")
    for _, btn in ipairs(rangeButtons) do
        if btn.yards == currentRange then
            btn:SetNormalFontObject("GameFontHighlight")
        else
            btn:SetNormalFontObject("GameFontNormal")
        end
    end

    local fm = addon:GetSetting("filterMode")
    if fm == "combat" then
        filterCombatBtn:SetNormalFontObject("GameFontHighlight")
        filterAllBtn:SetNormalFontObject("GameFontNormal")
    else
        filterAllBtn:SetNormalFontObject("GameFontHighlight")
        filterCombatBtn:SetNormalFontObject("GameFontNormal")
    end
end

optionsFrame:SetScript("OnShow", RefreshOptionsUI)

-- Toggle options via callback
addon:RegisterCallback("TOGGLE_OPTIONS", function()
    if optionsFrame:IsShown() then
        optionsFrame:Hide()
    else
        optionsFrame:Show()
    end
end)

-- Close with Escape
tinsert(UISpecialFrames, "SpikedQoLOptionsFrame")

----------------------------------------------------------------------
-- Initialize display after ADDON_LOADED
----------------------------------------------------------------------
addon:RegisterCallback("INIT", function()
    ApplyFramePosition()
    SetupDragging(addon:GetSetting("frameLocked"))
    rangeText:SetText(addon:GetSetting("range") .. "yd")

    if addon:GetSetting("enabled") then
        counterFrame:Show()
    else
        counterFrame:Hide()
    end
end)
