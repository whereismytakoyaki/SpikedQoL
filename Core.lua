local addonName, addon = ...

addon.enemyCount = 0

local scanFrame = CreateFrame("Frame")
local elapsed = 0
local scanning = false

-- Scan all nameplates and count hostile units within range
local function ScanEnemies()
    local count = 0
    local rangeItemID = addon:GetRangeItem()
    local filterCombat = (addon:GetSetting("filterMode") == "combat")
    local nameplates = C_NamePlate.GetNamePlates()

    for _, nameplate in ipairs(nameplates) do
        local unit = nameplate.namePlateUnitToken
        if unit then
            -- Must be attackable, alive
            if UnitCanAttack("player", unit) and not UnitIsDead(unit) then
                -- Range check via item
                local inRange = IsItemInRange(rangeItemID, unit)
                if inRange == true then
                    -- Combat filter
                    if not filterCombat or UnitAffectingCombat(unit) then
                        count = count + 1
                    end
                end
            end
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
    local interval = addon:GetSetting("updateInterval") or 0.2
    if elapsed < interval then return end
    elapsed = 0
    ScanEnemies()
end

local function StartScanning()
    if not scanning then
        scanning = true
        elapsed = 0
        scanFrame:SetScript("OnUpdate", OnUpdateHandler)
    end
end

local function StopScanning()
    if scanning then
        scanning = false
        scanFrame:SetScript("OnUpdate", nil)
        addon.enemyCount = 0
        addon:FireCallbacks("countUpdated", 0)
    end
end

-- React to enabled setting changes
addon:RegisterCallback("enabled", function(value)
    if value then
        StartScanning()
    else
        StopScanning()
    end
end)

-- Initialize after ADDON_LOADED
addon:RegisterCallback("INIT", function()
    -- Register events for rescan triggers
    scanFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
    scanFrame:RegisterEvent("NAME_PLATE_UNIT_ADDED")
    scanFrame:RegisterEvent("NAME_PLATE_UNIT_REMOVED")

    scanFrame:SetScript("OnEvent", function(self, event)
        -- Force an immediate rescan when nameplates change or zone transitions
        if addon:GetSetting("enabled") then
            elapsed = 999 -- trigger scan on next frame
        end
    end)

    if addon:GetSetting("enabled") then
        StartScanning()
    end
end)
