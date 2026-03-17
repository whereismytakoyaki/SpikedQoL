local addonName, addon = ...

-- LibSharedMedia reference (available after libs load)
local LSM = LibStub("LibSharedMedia-3.0")
addon.LSM = LSM

-- Outline options
addon.OUTLINE_OPTIONS = { "NONE", "OUTLINE", "THICKOUTLINE" }

-- Range-to-item mapping for IsItemInRange distance checks
-- Each entry: { yards, itemID }
addon.RANGE_ITEMS = {
    { 5,  37727 },
    { 8,  34368 },
    { 10, 32321 },
    { 15, 33069 },
    { 20, 10645 },
    { 25, 31463 },
    { 30, 34191 },
    { 35, 18904 },
    { 40, 28767 },
    { 45, 23836 },
}

-- Build a quick lookup: yards -> itemID
addon.RANGE_ITEM_MAP = {}
addon.VALID_RANGES = {}
for _, entry in ipairs(addon.RANGE_ITEMS) do
    addon.RANGE_ITEM_MAP[entry[1]] = entry[2]
    addon.VALID_RANGES[#addon.VALID_RANGES + 1] = entry[1]
end

-- Default settings
local defaults = {
    enabled = true,
    range = 40,
    filterMode = "all", -- "all" or "combat"
    frameLocked = false,
    framePoint = { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 },
    updateInterval = 0.2,
    -- Font settings
    fontName = LSM:GetDefault("font"),
    fontSize = 22,
    fontOutline = "OUTLINE",
    labelFontSize = 11,
    labelFontOutline = "OUTLINE",
}

-- Callback system
local callbacks = {}

function addon:RegisterCallback(key, func)
    if not callbacks[key] then
        callbacks[key] = {}
    end
    callbacks[key][#callbacks[key] + 1] = func
end

function addon:FireCallbacks(key, value)
    if callbacks[key] then
        for _, func in ipairs(callbacks[key]) do
            func(value)
        end
    end
end

-- Settings API
function addon:GetSetting(key)
    return SpikedQoLDB[key]
end

function addon:SetSetting(key, value)
    SpikedQoLDB[key] = value
    self:FireCallbacks(key, value)
end

function addon:GetRangeItem()
    return self.RANGE_ITEM_MAP[SpikedQoLDB.range or defaults.range]
end

function addon:GetValidRanges()
    return self.VALID_RANGES
end

-- Resolve font path from LSM font name
function addon:GetFontPath()
    return LSM:Fetch("font", SpikedQoLDB.fontName) or [[Fonts\FRIZQT__.TTF]]
end

-- ADDON_LOADED: merge saved variables with defaults
local initFrame = CreateFrame("Frame")
initFrame:RegisterEvent("ADDON_LOADED")
initFrame:SetScript("OnEvent", function(self, event, loadedAddon)
    if loadedAddon ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")

    -- Initialize or merge SavedVariables
    if not SpikedQoLDB then
        SpikedQoLDB = {}
    end
    for key, value in pairs(defaults) do
        if SpikedQoLDB[key] == nil then
            if type(value) == "table" then
                SpikedQoLDB[key] = {}
                for k, v in pairs(value) do
                    SpikedQoLDB[key][k] = v
                end
            else
                SpikedQoLDB[key] = value
            end
        end
    end

    addon:FireCallbacks("INIT")
end)

-- Slash commands
SLASH_SPIKEDQOL1 = "/sqol"
SLASH_SPIKEDQOL2 = "/spikedqol"

local function PrintHelp()
    print("|cff00ccffSpikedQoL|r commands:")
    print("  /sqol - Toggle options panel")
    print("  /sqol enable - Enable the addon")
    print("  /sqol disable - Disable the addon")
    print("  /sqol toggle - Toggle enabled state")
    print("  /sqol range <yards> - Set range (5/8/10/15/20/25/30/35/40/45)")
    print("  /sqol filter all - Count all enemies")
    print("  /sqol filter combat - Count only in-combat enemies")
    print("  /sqol lock - Lock frame position")
    print("  /sqol unlock - Unlock frame position")
    print("  /sqol reset - Reset frame to center")
    print("  /sqol help - Show this help")
end

SlashCmdList["SPIKEDQOL"] = function(msg)
    local cmd, arg = strsplit(" ", strtrim(msg), 2)
    cmd = strlower(cmd or "")
    arg = arg and strtrim(arg) or ""

    if cmd == "" or cmd == "config" or cmd == "options" then
        addon:FireCallbacks("TOGGLE_OPTIONS")
    elseif cmd == "enable" then
        addon:SetSetting("enabled", true)
        print("|cff00ccffSpikedQoL|r: Enabled")
    elseif cmd == "disable" then
        addon:SetSetting("enabled", false)
        print("|cff00ccffSpikedQoL|r: Disabled")
    elseif cmd == "toggle" then
        local new = not addon:GetSetting("enabled")
        addon:SetSetting("enabled", new)
        print("|cff00ccffSpikedQoL|r: " .. (new and "Enabled" or "Disabled"))
    elseif cmd == "range" then
        local yards = tonumber(arg)
        if yards and addon.RANGE_ITEM_MAP[yards] then
            addon:SetSetting("range", yards)
            print("|cff00ccffSpikedQoL|r: Range set to " .. yards .. " yards")
        else
            print("|cff00ccffSpikedQoL|r: Invalid range. Valid: 5, 8, 10, 15, 20, 25, 30, 35, 40, 45")
        end
    elseif cmd == "filter" then
        arg = strlower(arg)
        if arg == "all" then
            addon:SetSetting("filterMode", "all")
            print("|cff00ccffSpikedQoL|r: Filter set to All Enemies")
        elseif arg == "combat" then
            addon:SetSetting("filterMode", "combat")
            print("|cff00ccffSpikedQoL|r: Filter set to In-Combat Only")
        else
            print("|cff00ccffSpikedQoL|r: Invalid filter. Use 'all' or 'combat'")
        end
    elseif cmd == "lock" then
        addon:SetSetting("frameLocked", true)
        print("|cff00ccffSpikedQoL|r: Frame locked")
    elseif cmd == "unlock" then
        addon:SetSetting("frameLocked", false)
        print("|cff00ccffSpikedQoL|r: Frame unlocked")
    elseif cmd == "reset" then
        addon:SetSetting("framePoint", { point = "CENTER", relPoint = "CENTER", x = 0, y = 0 })
        print("|cff00ccffSpikedQoL|r: Frame position reset")
    elseif cmd == "help" then
        PrintHelp()
    else
        PrintHelp()
    end
end
