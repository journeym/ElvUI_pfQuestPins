local addonName = ...
local frame = CreateFrame("Frame")

local function GetPinHolder()
    return _G.ElvUI_MinimapHolder or _G.MinimapCluster or UIParent
end

local function FixPin(pin)
    if not pin or pin._elvuiFixed then return end

    local holder = GetPinHolder()
    if pin:GetParent() == Minimap then
        pin:SetParent(holder)
    end

    pin:SetFrameStrata("MEDIUM")
    pin:SetFrameLevel((Minimap:GetFrameLevel() or 2) + 10)
    pin._elvuiFixed = true
end

local function ScanAndFixAllPins()
    -- 1. Check pfMap minimap pin tables if exposed
    if pfMap and pfMap.pins then
        for _, pin in pairs(pfMap.pins) do
            FixPin(pin)
        end
    end

    if pfMap and pfMap.minimap then
        for _, pin in pairs(pfMap.minimap) do
            FixPin(pin)
        end
    end

    -- 2. Scan global pfMiniMapPin frames (1 to 1000)
    for i = 1, 1000 do
        local pin = _G["pfMiniMapPin" .. i]
        if pin then
            FixPin(pin)
        end
    end

    -- 3. Scan any remaining child frames currently parented to Minimap from pfQuest
    local children = { Minimap:GetChildren() }
    for _, child in ipairs(children) do
        local name = child:GetName()
        if name and (string.find(name, "^pfMiniMap") or string.find(name, "^pfQuest")) then
            FixPin(child)
        end
    end
end

local function HookpfQuest()
    if pfMap and pfMap.UpdateMinimap and not pfMap._elvuiHooked then
        hooksecurefunc(pfMap, "UpdateMinimap", ScanAndFixAllPins)
        pfMap._elvuiHooked = true
    end

    if pfMap and pfMap.BuildMinimap and not pfMap._elvuiBuildHooked then
        hooksecurefunc(pfMap, "BuildMinimap", ScanAndFixAllPins)
        pfMap._elvuiBuildHooked = true
    end
end

-- Periodic lightweight check for newly spawned pins
local elapsedTotal = 0
frame:SetScript("OnUpdate", function(self, elapsed)
    elapsedTotal = elapsedTotal + elapsed
    if elapsedTotal >= 1.0 then
        elapsedTotal = 0
        HookpfQuest()
        ScanAndFixAllPins()
    end
end)

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("QUEST_LOG_UPDATE")
frame:SetScript("OnEvent", function()
    HookpfQuest()
    ScanAndFixAllPins()
end)

-- Optional slash command to force a manual refresh
SLASH_ELVUIPFQUEST1 = "/fixpins"
SlashCmdList["ELVUIPFQUEST"] = function()
    HookpfQuest()
    ScanAndFixAllPins()
    print("|cff1784d1ElvUI_pfQuestPins:|r Refreshed minimap pins.")
end
