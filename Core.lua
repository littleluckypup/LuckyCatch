local ADDON_NAME, NS = ...

NS.Version = "0.2.0"
NS.Callbacks = {}

-- Default SavedVariables schema
local DB_DEFAULTS = {
    discoveredIDs = {},   -- [itemName] = itemID (auto-fills nil Forever IDs)
    catches = {
        totalCasts = 0,
        zones = {},       -- [zoneKey] = { casts = N, items = { [itemID] = count } }
    },
    cooldowns = {},       -- Fallback manual timestamps (e.g., Dedicated Study)
    ui = {
        hudLocked = false,
        hudScale = 1.0,
        hudPoint = { "CENTER", "UIParent", "CENTER", 0, 180 },
        showHUD = true,
    },
}

local function ApplyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            ApplyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

---------------------------------------------------------------------------
-- Pub/Sub Callbacks (used by Step 3 HUD & EncyclopediaFrame)
---------------------------------------------------------------------------
function NS:RegisterCallback(event, fn)
    self.Callbacks[event] = self.Callbacks[event] or {}
    table.insert(self.Callbacks[event], fn)
end

function NS:Fire(event, ...)
    local list = self.Callbacks[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then
            self:Print("|cffff5555Callback error (" .. event .. "):|r " .. tostring(err))
        end
    end
end

---------------------------------------------------------------------------
-- Formatting & Utility Helpers
---------------------------------------------------------------------------
function NS:Print(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff89CFF0[Lucky Catch]|r " .. tostring(msg))
end

function NS:FormatMoney(copper)
    if not copper or copper <= 0 then return "|cff888888--|r" end
    copper = math.floor(copper + 0.5)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    if g > 0 then
        return string.format("|cffffd700%dg|r |cffc7c7cf%ds|r", g, s)
    elseif s > 0 then
        return string.format("|cffc7c7cf%ds|r |cffeda55f%dc|r", s, c)
    else
        return string.format("|cffeda55f%dc|r", c)
    end
end

function NS:FormatDuration(seconds)
    if not seconds or seconds <= 0 then return "Ready" end
    seconds = math.floor(seconds)
    local h = math.floor(seconds / 3600)
    local m = math.floor((seconds % 3600) / 60)
    local s = seconds % 60
    if h > 0 then
        return string.format("%dh %02dm", h, m)
    elseif m > 0 then
        return string.format("%dm %02ds", m, s)
    else
        return string.format("%ds", s)
    end
end

---------------------------------------------------------------------------
-- Current Zone & Subzone Resolution
---------------------------------------------------------------------------
function NS:GetCurrentZoneInfo()
    local zoneName = GetZoneText() or ""
    local subZone = GetSubZoneText() or ""

    if subZone ~= "" and self.SubzoneOverrides[subZone] then
        local ov = self.SubzoneOverrides[subZone]
        local parent = self.ZonesDB[ov.parentZone]
        return {
            name = subZone .. " (" .. ov.parentZone .. ")",
            zoneKey = subZone,
            parentZone = ov.parentZone,
            minSkill = ov.minSkill,
            noMissSkill = ov.noMissSkill,
            fish = ov.fish,
            pools = ov.pools or (parent and parent.pools) or {},
            trainers = parent and parent.trainers or {},
            hazards = parent and parent.hazards,
            notes = ov.notes,
            isOverride = true,
        }
    end

    local z = self.ZonesDB[zoneName]
    if z then
        return {
            name = zoneName,
            zoneKey = zoneName,
            parentZone = zoneName,
            minSkill = z.minSkill,
            noMissSkill = z.noMissSkill,
            fish = z.fish or {},
            pools = z.pools or {},
            trainers = z.trainers or {},
            hazards = z.hazards,
            notes = z.notes,
            isForeverNew = z.isForeverNew,
            isOverride = false,
        }
    end

    return {
        name = (zoneName ~= "" and zoneName) or "Unknown Zone",
        zoneKey = zoneName,
        minSkill = nil,
        noMissSkill = nil,
        fish = {},
        pools = {},
        trainers = {},
        notes = "No fishing data recorded for this zone yet.",
    }
end

---------------------------------------------------------------------------
-- Runtime ItemID Discovery (auto-populates nil Forever itemIDs)
---------------------------------------------------------------------------
function NS:RegisterDiscoveredItem(itemName, itemID)
    if not itemName or not itemID or itemID <= 0 then return end

    local changed = false

    -- Check FishDB
    local fish = self.FishByName[itemName]
    if fish and not fish.itemID then
        fish.itemID = itemID
        self.FishByID[itemID] = fish
        changed = true
    end

    -- Check EnhancementsDB categories
    local groups = {
        self.EnhancementsDB.Poles,
        self.EnhancementsDB.Lures,
        self.EnhancementsDB.GearAndEnchants,
        self.EnhancementsDB.FoodsAndConsumables,
        self.EnhancementsDB.CampObjects,
        self.EnhancementsDB.SpecialItems,
    }
    for _, list in ipairs(groups) do
        for _, entry in ipairs(list) do
            if entry.name == itemName and not entry.itemID then
                entry.itemID = itemID
                changed = true
                if list == self.EnhancementsDB.Poles then self.PolesByID[itemID] = entry end
                if list == self.EnhancementsDB.Lures then self.LuresByID[itemID] = entry end
            end
        end
    end

    if changed and LuckyCatchDB then
        LuckyCatchDB.discoveredIDs[itemName] = itemID
        self:Print("Discovered Forever itemID for |cff7C3AED" .. itemName .. "|r: " .. itemID)
        self:Fire("ITEM_DISCOVERED", itemName, itemID)
    end
end

function NS:HydrateDiscoveredIDs()
    if not LuckyCatchDB or not LuckyCatchDB.discoveredIDs then return end
    for name, id in pairs(LuckyCatchDB.discoveredIDs) do
        self:RegisterDiscoveredItem(name, id)
    end
end

function NS:ScanBagsForUnknownIDs()
    for bag = 0, 4 do
        local slots = C_Container.GetContainerNumSlots(bag)
        for slot = 1, slots do
            local itemID = C_Container.GetContainerItemID(bag, slot)
            if itemID then
                local name = C_Item.GetItemInfo(itemID)
                if name then
                    self:RegisterDiscoveredItem(name, itemID)
                end
            end
        end
    end
end

---------------------------------------------------------------------------
-- Main Event Frame
---------------------------------------------------------------------------
local EventFrame = CreateFrame("Frame")
EventFrame:RegisterEvent("ADDON_LOADED")
EventFrame:RegisterEvent("PLAYER_LOGIN")
EventFrame:RegisterEvent("ZONE_CHANGED")
EventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
EventFrame:RegisterEvent("ZONE_CHANGED_INDOORS")
EventFrame:RegisterEvent("BAG_UPDATE_DELAYED")

EventFrame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON_NAME then
        LuckyCatchDB = LuckyCatchDB or {}
        ApplyDefaults(LuckyCatchDB, DB_DEFAULTS)
        NS:HydrateDiscoveredIDs()
    elseif event == "PLAYER_LOGIN" then
        NS:ScanBagsForUnknownIDs()
        if NS.SkillTracker then NS.SkillTracker:Refresh() end
        NS:Print("v" .. NS.Version .. " loaded. Type |cff89CFF0/lc help|r for commands.")
        NS:Fire("READY")
    elseif event == "BAG_UPDATE_DELAYED" then
        NS:ScanBagsForUnknownIDs()
        if NS.SkillTracker then NS.SkillTracker:Refresh() end
        NS:Fire("BAGS_UPDATED")
    elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_NEW_AREA" or event == "ZONE_CHANGED_INDOORS" then
        NS:Fire("ZONE_UPDATED", NS:GetCurrentZoneInfo())
    end
end)

---------------------------------------------------------------------------
-- Slash Commands (usable now for testing & in Step 3 for UI toggling)
---------------------------------------------------------------------------
SLASH_LUCKYCATCH1 = "/lc"
SLASH_LUCKYCATCH2 = "/luckycatch"

SlashCmdList["LUCKYCATCH"] = function(msg)
    local cmd = (msg or ""):lower():match("^%s*(%S*)")

    if cmd == "" or cmd == "toggle" then
        if NS.Encyclopedia and NS.Encyclopedia.Toggle then
            NS.Encyclopedia:Toggle()
        else
            NS:Print("UI loads in Step 3. Try: |cff89CFF0/lc status|r, |cff89CFF0/lc zone|r, |cff89CFF0/lc buffs|r, |cff89CFF0/lc stats|r")
        end
    elseif cmd == "hud" then
        if NS.HUD and NS.HUD.Toggle then
            NS.HUD:Toggle()
        else
            NS:Print("HUD loads in Step 3.")
        end
    elseif cmd == "status" then
        local st = NS.SkillTracker:GetSnapshot()
        local tw = NS.TimeWindows:GetSnapshot()
        local z = NS:GetCurrentZoneInfo()
        NS:Print(string.format("Skill: |cff00ff00%d|r (Base %d/%d + Gear/Mod %d + Lure %d + Buffs %d)",
            st.total, st.base, st.max, st.modifier, st.lureBonus, st.auraBonus))
        if z.minSkill then
            local statusText = st.total >= z.noMissSkill and "|cff00ff00100% Catch|r"
                or (st.total >= z.minSkill and ("|cffffff00Can Escape (need +" .. (z.noMissSkill - st.total) .. ")|r")
                or ("|cffff5555Cannot Cast (need +" .. (z.minSkill - st.total) .. ")|r"))
            NS:Print(string.format("Zone: |cff89CFF0%s|r (%d/%d) — %s", z.name, z.minSkill, z.noMissSkill, statusText))
        else
            NS:Print("Zone: |cff89CFF0" .. z.name .. "|r (No fishing bracket)")
        end
        NS:Print(string.format("Window: %s (%s left) | Season: %s | Extravaganza: %s",
            tw.blockLabel, NS:FormatDuration(tw.secondsToNextBlock), tw.seasonLabel, tw.extravaganzaText))
    elseif cmd == "zone" then
        local z = NS:GetCurrentZoneInfo()
        NS:Print("Fish in |cff89CFF0" .. z.name .. "|r:")
        if #z.fish == 0 then
            NS:Print("  None listed for this zone.")
            return
        end
        for _, key in ipairs(z.fish) do
            local f = NS.FishByKey[key]
            if f then
                local price, src = NS.Pricing:GetItemPrice(f.itemID)
                local availability = NS.TimeWindows:GetFishStatus(f)
                NS:Print(string.format("  %s [%s] — %s (%s)",
                    f.name, availability.coloredLabel, NS:FormatMoney(price), src))
            end
        end
    elseif cmd == "buffs" then
        local st = NS.SkillTracker:GetSnapshot()
        NS:Print("Active Lure: " .. (st.lureName and (st.lureName .. " (" .. NS:FormatDuration(st.lureRemaining) .. ")") or "None"))
        if #st.activeAuras > 0 then
            for _, a in ipairs(st.activeAuras) do
                NS:Print("  Buff: " .. a.name .. (a.remaining and (" (" .. NS:FormatDuration(a.remaining) .. ")") or ""))
            end
        else
            NS:Print("  No active fishing food, coin, or camp buffs.")
        end
        local rec = NS.SkillTracker:GetRecommendedLure(NS:GetCurrentZoneInfo())
        if rec then
            NS:Print("Suggested Lure in Bags: |cff00ff00" .. rec.name .. "|r (+" .. rec.bonus .. ", qty " .. rec.count .. ")")
        end
    elseif cmd == "stats" then
        local s = NS.CatchLogger:GetSessionSummary()
        NS:Print(string.format("Session: %d casts, %d items caught | Est. Value: %s | Rate: %s/hr",
            s.casts, s.totalItems, NS:FormatMoney(s.totalValue), NS:FormatMoney(s.goldPerHour)))
    elseif cmd == "reset" then
        NS.CatchLogger:ResetSession()
        NS:Print("Session stats reset.")
    else
        NS:Print("Commands: |cff89CFF0/lc status|r, |cff89CFF0/lc zone|r, |cff89CFF0/lc buffs|r, |cff89CFF0/lc stats|r, |cff89CFF0/lc reset|r")
    end
end