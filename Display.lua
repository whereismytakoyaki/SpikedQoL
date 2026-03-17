local addonName, addon = ...
local LSM = addon.LSM

----------------------------------------------------------------------
-- Helper: apply font settings to a FontString
----------------------------------------------------------------------
local function ApplyFont(fontString, fontName, fontSize, fontOutline)
    local path = LSM:Fetch("font", fontName) or [[Fonts\FRIZQT__.TTF]]
    local outline = (fontOutline == "NONE") and "" or fontOutline
    fontString:SetFont(path, fontSize, outline)
end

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
local countText = counterFrame:CreateFontString(nil, "OVERLAY")
countText:SetPoint("CENTER", counterFrame, "CENTER", 0, 4)
countText:SetText("0")

-- Range label (small)
local rangeText = counterFrame:CreateFontString(nil, "OVERLAY")
rangeText:SetPoint("BOTTOM", counterFrame, "BOTTOM", 0, 4)
rangeText:SetTextColor(0.7, 0.7, 0.7)
rangeText:SetText("40yd")

-- Apply all font settings to both text elements
local function RefreshFonts()
    local fontName = addon:GetSetting("fontName")
    local fontSize = addon:GetSetting("fontSize")
    local fontOutline = addon:GetSetting("fontOutline")
    local labelSize = addon:GetSetting("labelFontSize")
    local labelOutline = addon:GetSetting("labelFontOutline")
    ApplyFont(countText, fontName, fontSize, fontOutline)
    ApplyFont(rangeText, fontName, labelSize, labelOutline)
end

-- Color the count based on thresholds
local function UpdateCountDisplay(count)
    countText:SetText(tostring(count))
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
    UpdateCountDisplay(count)
end)

-- Update range label when range changes
addon:RegisterCallback("range", function(value)
    rangeText:SetText(value .. "yd")
end)

-- Refresh fonts when any font setting changes
addon:RegisterCallback("fontName", function() RefreshFonts() end)
addon:RegisterCallback("fontSize", function() RefreshFonts() end)
addon:RegisterCallback("fontOutline", function() RefreshFonts() end)
addon:RegisterCallback("labelFontSize", function() RefreshFonts() end)
addon:RegisterCallback("labelFontOutline", function() RefreshFonts() end)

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
    counterFrame:SetShown(value)
end)

----------------------------------------------------------------------
-- Options Panel
----------------------------------------------------------------------
local optionsFrame = CreateFrame("Frame", "SpikedQoLOptionsFrame", UIParent, "BackdropTemplate")
optionsFrame:SetSize(320, 460)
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

-- Helper: section header
local function CreateSectionHeader(parent, text, yOffset)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yOffset)
    header:SetText("|cff00ccff" .. text .. "|r")
    return header
end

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

----------------------------------------------------------------------
-- General section
----------------------------------------------------------------------
CreateSectionHeader(optionsFrame, "General", -40)

local enableCB = CreateCheckbox(optionsFrame, 20, -56, "Enable Enemy Counter", "enabled")
local lockCB = CreateCheckbox(optionsFrame, 20, -82, "Lock Frame Position", "frameLocked")

----------------------------------------------------------------------
-- Range section
----------------------------------------------------------------------
CreateSectionHeader(optionsFrame, "Detection Range", -114)

local rangeContainer = CreateFrame("Frame", nil, optionsFrame)
rangeContainer:SetSize(280, 60)
rangeContainer:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 20, -130)

local rangeButtons = {}
local ranges = addon:GetValidRanges()
local cols = 5
local btnW, btnH = 50, 24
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
    end)
    rangeButtons[#rangeButtons + 1] = btn
end

-- Highlight active range button
local function UpdateRangeButtons()
    local currentRange = addon:GetSetting("range")
    for _, btn in ipairs(rangeButtons) do
        if btn.yards == currentRange then
            btn:SetNormalFontObject("GameFontHighlight")
        else
            btn:SetNormalFontObject("GameFontNormal")
        end
    end
end

addon:RegisterCallback("range", function() UpdateRangeButtons() end)

----------------------------------------------------------------------
-- Filter section
----------------------------------------------------------------------
CreateSectionHeader(optionsFrame, "Filter Mode", -194)

local filterAllBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
filterAllBtn:SetSize(130, 26)
filterAllBtn:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 20, -210)
filterAllBtn:SetText("All Enemies")

local filterCombatBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
filterCombatBtn:SetSize(130, 26)
filterCombatBtn:SetPoint("LEFT", filterAllBtn, "RIGHT", spacing, 0)
filterCombatBtn:SetText("In-Combat Only")

local function UpdateFilterButtons()
    local fm = addon:GetSetting("filterMode")
    if fm == "combat" then
        filterCombatBtn:SetNormalFontObject("GameFontHighlight")
        filterAllBtn:SetNormalFontObject("GameFontNormal")
    else
        filterAllBtn:SetNormalFontObject("GameFontHighlight")
        filterCombatBtn:SetNormalFontObject("GameFontNormal")
    end
end

filterAllBtn:SetScript("OnClick", function()
    addon:SetSetting("filterMode", "all")
end)

filterCombatBtn:SetScript("OnClick", function()
    addon:SetSetting("filterMode", "combat")
end)

addon:RegisterCallback("filterMode", function() UpdateFilterButtons() end)

----------------------------------------------------------------------
-- Font section (SharedMedia-powered)
----------------------------------------------------------------------
CreateSectionHeader(optionsFrame, "Font Settings", -248)

-- Font dropdown (scrollable list via dropdown)
local fontLabel = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
fontLabel:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24, -266)
fontLabel:SetText("Font:")

local fontDropdown = CreateFrame("Frame", "SpikedQoLFontDropdown", optionsFrame, "UIDropDownMenuTemplate")
fontDropdown:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 60, -260)
UIDropDownMenu_SetWidth(fontDropdown, 180)

local function FontDropdown_Initialize(self, level)
    local fonts = LSM:List("font")
    local currentFont = addon:GetSetting("fontName")
    for _, fontName in ipairs(fonts) do
        local info = UIDropDownMenu_CreateInfo()
        info.text = fontName
        info.checked = (fontName == currentFont)
        info.func = function()
            addon:SetSetting("fontName", fontName)
            UIDropDownMenu_SetText(fontDropdown, fontName)
            CloseDropDownMenus()
        end
        -- Preview font in the dropdown item
        local fontPath = LSM:Fetch("font", fontName)
        if fontPath then
            info.fontObject = nil
            info.customFont = fontPath
        end
        UIDropDownMenu_AddButton(info, level)
    end
end

-- Count font size slider
local function CreateSlider(parent, x, y, label, minVal, maxVal, step, settingKey)
    local slider = CreateFrame("Slider", "SpikedQoL_" .. settingKey .. "_Slider", parent, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
    slider:SetSize(180, 17)
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(step)
    slider:SetObeyStepOnDrag(true)
    slider.Text = slider.Text or _G[slider:GetName() .. "Text"]
    slider.Low = slider.Low or _G[slider:GetName() .. "Low"]
    slider.High = slider.High or _G[slider:GetName() .. "High"]
    if slider.Text then slider.Text:SetText(label) end
    if slider.Low then slider.Low:SetText(tostring(minVal)) end
    if slider.High then slider.High:SetText(tostring(maxVal)) end
    slider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        addon:SetSetting(settingKey, value)
        if self.Text then
            self.Text:SetText(label .. ": " .. value)
        end
    end)
    slider.settingKey = settingKey
    slider.label = label
    return slider
end

local fontSizeSlider = CreateSlider(optionsFrame, 24, -304, "Count Size", 8, 48, 1, "fontSize")
local labelSizeSlider = CreateSlider(optionsFrame, 24, -348, "Label Size", 6, 24, 1, "labelFontSize")

-- Outline selector for count text
local outlineLabel = optionsFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
outlineLabel:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24, -378)
outlineLabel:SetText("Outline:")

local outlineButtons = {}
local outlineOptions = addon.OUTLINE_OPTIONS
for i, outline in ipairs(outlineOptions) do
    local btn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
    btn:SetSize(85, 22)
    btn:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 24 + (i - 1) * 89, -392)
    btn:SetText(outline == "NONE" and "None" or outline == "OUTLINE" and "Outline" or "Thick")
    btn.outline = outline
    btn:SetScript("OnClick", function()
        addon:SetSetting("fontOutline", outline)
        addon:SetSetting("labelFontOutline", outline)
    end)
    outlineButtons[#outlineButtons + 1] = btn
end

local function UpdateOutlineButtons()
    local cur = addon:GetSetting("fontOutline")
    for _, btn in ipairs(outlineButtons) do
        if btn.outline == cur then
            btn:SetNormalFontObject("GameFontHighlight")
        else
            btn:SetNormalFontObject("GameFontNormal")
        end
    end
end

addon:RegisterCallback("fontOutline", function() UpdateOutlineButtons() end)

----------------------------------------------------------------------
-- Reset position button
----------------------------------------------------------------------
local resetBtn = CreateFrame("Button", nil, optionsFrame, "UIPanelButtonTemplate")
resetBtn:SetSize(280, 28)
resetBtn:SetPoint("TOPLEFT", optionsFrame, "TOPLEFT", 20, -426)
resetBtn:SetText("Reset Frame Position")
resetBtn:SetScript("OnClick", function()
    addon:SetSetting("framePoint", { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 })
    print("|cff00ccffSpikedQoL|r: Frame position reset")
end)

----------------------------------------------------------------------
-- Refresh all UI state when options panel is shown
----------------------------------------------------------------------
local function RefreshOptionsUI()
    enableCB:SetChecked(addon:GetSetting("enabled"))
    lockCB:SetChecked(addon:GetSetting("frameLocked"))
    UpdateRangeButtons()
    UpdateFilterButtons()
    UpdateOutlineButtons()

    UIDropDownMenu_Initialize(fontDropdown, FontDropdown_Initialize)
    UIDropDownMenu_SetText(fontDropdown, addon:GetSetting("fontName"))

    local fs = addon:GetSetting("fontSize")
    fontSizeSlider:SetValue(fs)
    if fontSizeSlider.Text then fontSizeSlider.Text:SetText("Count Size: " .. fs) end

    local ls = addon:GetSetting("labelFontSize")
    labelSizeSlider:SetValue(ls)
    if labelSizeSlider.Text then labelSizeSlider.Text:SetText("Label Size: " .. ls) end
end

optionsFrame:SetScript("OnShow", RefreshOptionsUI)

-- Toggle options via callback
addon:RegisterCallback("TOGGLE_OPTIONS", function()
    optionsFrame:SetShown(not optionsFrame:IsShown())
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
    RefreshFonts()
    counterFrame:SetShown(addon:GetSetting("enabled"))
end)
