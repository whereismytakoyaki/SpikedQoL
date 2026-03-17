local addonName, addon = ...

addon.enemyCount = 0

local scanFrame = CreateFrame("Frame")
local elapsed = 0
local scanning = false
local dirty = true -- force first scan

-- Cache frequently used globals as upvalues for performance
local C_NamePlate_GetNamePlates = C_NamePlate.GetNamePlates
local UnitCanAttack = UnitCanAttack
local UnitIsDead = UnitIsDead
local UnitAffectingCombat = UnitAffectingCombat
local IsItemInRange = IsItemInRange
local ipairs = ipairs

-- Cached settings (avoid table lookups every scan tick)
local cachedRangeItem = nil
local cachedFilterCombat = false
local cachedInterval = 0.2

local function RefreshCachedSettings()
    cachedRangeItem = addon:GetRangeItem()
    cachedFilterCombat = (addon:GetSetting("filterMode") == "combat")
    cachedInterval = addon:GetSetting("updateInterval") or 0.2
end

-- Scan all nameplates and count hostile units within range
local function ScanEnemies()
    local count = 0
    local nameplates = C_NamePlate_GetNamePlates()

    for i = 1, #nameplates do
        local unit = nameplates[i].namePlateUnitToken
        if unit
            and UnitCanAttack("player", unit)
            and not UnitIsDead(unit)
            and IsItemInRange(cachedRangeItem, unit) == true
            and (not cachedFilterCombat or UnitAffectingCombat(unit))
        then
            count = count + 1
        end
    end

    if count ~= addon.enemyCount then
        addon.enemyCount = count
        addon:FireCallbacks("countUpdated", count)
    end
end

-- OnUpdate handler with throttle
local function OnUpdateHandler(self, elap)
    elapsed = elapsed + elap
    if elapsed < cachedInterval then return end
    elapsed = 0
    ScanEnemies()
end

local function StartScanning()
    if not scanning then
        scanning = true
        elapsed = 0
        RefreshCachedSettings()
        scanFrame:SetScript("OnUpdate", OnUpdateHandler)
    end
end

local function StopScanning()
    if scanning then
        scanning = false
        scanFrame:SetScript("OnUpdate", nil)
        if addon.enemyCount ~= 0 then
            addon.enemyCount = 0
            addon:FireCallbacks("countUpdated", 0)
        end
    end
end

-- React to settings changes: refresh cached values
addon:RegisterCallback("enabled", function(value)
    if value then
        StartScanning()
    else
        StopScanning()
    end
end)

addon:RegisterCallback("range", function()
    cachedRangeItem = addon:GetRangeItem()
end)

addon:RegisterCallback("filterMode", function()
    cachedFilterCombat = (addon:GetSetting("filterMode") == "combat")
end)

addon:RegisterCallback("updateInterval", function()
    cachedInterval = addon:GetSetting("updateInterval") or 0.2
end)

-- Initialize after ADDON_LOADED
addon:RegisterCallback("INIT", function()
    scanFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    scanFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
    scanFrame:RegisterEvent("PLAYER_ENTERING_WORLD")

    scanFrame:SetScript("OnEvent", function()
        -- Mark for immediate rescan on next tick
        if scanning then
            elapsed = cachedInterval
        end
    end)

    if addon:GetSetting("enabled") then
        StartScanning()
    end
end)
