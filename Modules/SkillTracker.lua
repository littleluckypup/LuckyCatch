local _, NS = ...

local ST = {}
NS.SkillTracker = ST

-- Enchant ID -> permanent pole/glove bonus
local PERMANENT_LINE_ENCHANT_ID = 2603 -- High Test Eternium Fishing Line (+5)
local GLOVE_FISHING_ENCHANT_ID  = 846  -- Enchant Gloves - Fishing (+2)

-- Aura name keyword patterns for Forever fishing buffs (coin, camp objects, misc)
local AURA_MATCHERS = {
    { pattern = "Shiny Silver Coin",     bonus = 30, kind = "coin" },
    { pattern = "Loch Frenzy Delight",   bonus = 3,  kind = "food" },
    { pattern = "Fillet of Frenzy",      bonus = 5,  kind = "food" },
    { pattern = "Bristle Whisker",       bonus = 8,  kind = "food" },
    { pattern = "Rockscale Cod",         bonus = 12, kind = "food" },
    { pattern = "Filet of Redgill",      bonus = 18, kind = "food" },
    { pattern = "Spinefin Halibut",      bonus = 18, kind = "food" },
    { pattern = "Uncommon Fishing",      bonus = 0,  kind = "camp" },
    { pattern = "Rare Fishing",          bonus = 0,  kind = "camp" },
    { pattern = "Fish Bowl",             bonus = 0,  kind = "camp" },
    { pattern = "Fishing Rack",          bonus = 0,  kind = "camp" },
    { pattern = "Fishing Hut",           bonus = 0,  kind = "camp" },
    { pattern = "Fishing",               bonus = 0,  kind = "other" },
}

local snapshot = {
    base = 0, max = 0, modifier = 0,
    poleBonus = 0, poleName = nil, poleID = nil, hasEterniumLine = false,
    lureBonus = 0, lureName = nil, lureRemaining = 0,
    auraBonus = 0, activeAuras = {},
    total = 0,
    cooldowns = {},
}

---------------------------------------------------------------------------
-- 12.x Secret-Value & Combat Safety Helpers
---------------------------------------------------------------------------
local function IsSecret(v)
    return (issecretvalue and issecretvalue(v)) and true or false
end

local function AreAurasRestricted()
    if InCombatLockdown and InCombatLockdown() then
        return true
    end
    if C_Secrets and C_Secrets.ShouldAurasBeSecret then
        local ok, restricted = pcall(C_Secrets.ShouldAurasBeSecret)
        if ok and restricted then
            return true
        end
    end
    return false
end

---------------------------------------------------------------------------
-- Dual-Compatible Base Fishing Skill Reader (Mainline 12.x + Classic API)
---------------------------------------------------------------------------
local function ReadProfessionSkill()
    if GetProfessions and GetProfessionInfo then
        local _, _, _, fishingIdx = GetProfessions()
        if fishingIdx then
            local _, _, skillLevel, maxSkillLevel, _, _, _, skillModifier = GetProfessionInfo(fishingIdx)
            if skillLevel then
                return skillLevel, maxSkillLevel or 300, skillModifier or 0
            end
        end
    end

    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, isHeader, _, skillRank, numTempPoints, skillModifier, skillMaxRank = GetSkillLineInfo(i)
            if not isHeader and name == "Fishing" then
                return skillRank or 0, skillMaxRank or 300, (skillModifier or 0) + (numTempPoints or 0)
            end
        end
    end

    return 0, 0, 0
end

local function InspectEquippedPole()
    local itemID = GetInventoryItemID("player", 16) -- MainHandSlot
    if not itemID then return nil, nil, 0, false end

    local pole = NS.PolesByID and NS.PolesByID[itemID]
    local hasLine = false
    local link = GetInventoryItemLink("player", 16)
    if link then
        local enchantID = tonumber(link:match("item:%d+:(%d+)"))
        if enchantID == PERMANENT_LINE_ENCHANT_ID then
            hasLine = true
        end
    end

    if pole then
        return itemID, pole.name, pole.bonus, hasLine
    end
    return nil, nil, 0, false
end

local function InspectActiveLure(hasPole)
    if not hasPole then return nil, 0, 0 end

    local hasMH, mhExp, _, mhEnchantID = GetWeaponEnchantInfo()
    if not hasMH or IsSecret(mhExp) or not mhExp or mhExp <= 0 then
        return nil, 0, 0
    end

    local remaining = mhExp / 1000
    local lure = (not IsSecret(mhEnchantID)) and mhEnchantID and NS.LuresByEnchantID and NS.LuresByEnchantID[mhEnchantID]
    if lure then
        return lure.name, lure.bonus, remaining
    end

    local idText = (not IsSecret(mhEnchantID) and mhEnchantID) and tostring(mhEnchantID) or "?"
    return "Active Lure (ID " .. idText .. ")", 0, remaining
end

---------------------------------------------------------------------------
-- Well Fed Fishing Food Inspector (reads live buff tooltip / spell desc)
---------------------------------------------------------------------------
local function ParseFishingBonusFromText(text)
    if IsSecret(text) or type(text) ~= "string" or text == "" then return nil end
    local lower = text:lower()
    if not lower:find("fishing", 1, true) then return nil end

    local bonus = tonumber(lower:match("fishing[^%d%%]*by%s*(%d+)"))
        or tonumber(lower:match("%+?%s*(%d+)%s+fishing"))
        or tonumber(lower:match("fishing[^%d%%]*(%d+)"))

    return bonus or 0
end

local function GetWellFedFishingBonus(aura)
    -- 1. Inspect live buff tooltip (Mainline / Forever 12.x API)
    if aura.auraInstanceID and not IsSecret(aura.auraInstanceID)
        and C_TooltipInfo and C_TooltipInfo.GetUnitBuffByAuraInstanceID
    then
        local ok, tip = pcall(C_TooltipInfo.GetUnitBuffByAuraInstanceID, "player", aura.auraInstanceID)
        if ok and tip and tip.lines then
            for _, line in ipairs(tip.lines) do
                local bonus = ParseFishingBonusFromText(line.leftText)
                if bonus ~= nil then
                    return bonus
                end
            end
        end
    end

    -- 2. Fallback: Spell description lookup
    if aura.spellId and not IsSecret(aura.spellId)
        and C_Spell and C_Spell.GetSpellDescription
    then
        local ok, desc = pcall(C_Spell.GetSpellDescription, aura.spellId)
        if ok and desc then
            local bonus = ParseFishingBonusFromText(desc)
            if bonus ~= nil then
                return bonus
            end
        end
    end

    return nil
end

local function GetCachedAuras(now)
    local kept = {}
    local bonus = 0
    for _, a in ipairs(snapshot.activeAuras or {}) do
        if not a.expirationTime or a.expirationTime > now then
            local rem = a.expirationTime and math.max(0, a.expirationTime - now) or nil
            table.insert(kept, {
                name = a.name,
                icon = a.icon,
                kind = a.kind,
                bonus = a.bonus or 0,
                expirationTime = a.expirationTime,
                remaining = rem,
                spellId = a.spellId,
            })
            bonus = bonus + (a.bonus or 0)
        end
    end
    return kept, bonus
end

local function ScanFishingAuras()
    local now = GetTime()

    -- Never touch aura APIs while combat/secret restrictions are active
    if AreAurasRestricted() then
        return GetCachedAuras(now)
    end

    local found = {}
    local auraBonus = 0

    if AuraUtil and AuraUtil.ForEachAura then
        local ok = pcall(AuraUtil.ForEachAura, "player", "HELPFUL", nil, function(aura)
            if not aura or IsSecret(aura) then return end
            local auraName = aura.name
            if IsSecret(auraName) or type(auraName) ~= "string" then return end

            local expTime = (not IsSecret(aura.expirationTime) and type(aura.expirationTime) == "number" and aura.expirationTime > 0)
                and aura.expirationTime or nil
            local rem = expTime and math.max(0, expTime - now) or nil
            local icon = (not IsSecret(aura.icon)) and aura.icon or nil
            local spellId = (not IsSecret(aura.spellId) and type(aura.spellId) == "number") and aura.spellId or nil

            -- 1. Check Well Fed / Feast buffs for Fishing bonus text
            local lowerName = auraName:lower()
            if lowerName:find("well fed", 1, true) or lowerName:find("feast", 1, true) then
                local fishBonus = GetWellFedFishingBonus(aura)
                if fishBonus ~= nil then
                    local label = fishBonus > 0
                        and string.format("Well Fed (+%d Fish)", fishBonus)
                        or "Well Fed (Fishing)"
                    table.insert(found, {
                        name = label,
                        icon = icon,
                        kind = "food",
                        bonus = fishBonus,
                        expirationTime = expTime,
                        remaining = rem,
                        spellId = spellId,
                    })
                    auraBonus = auraBonus + fishBonus
                    return
                end
            end

            -- 2. Check named fishing / camp / coin buffs
            for _, m in ipairs(AURA_MATCHERS) do
                if auraName:find(m.pattern, 1, true) then
                    table.insert(found, {
                        name = auraName,
                        icon = icon,
                        kind = m.kind,
                        bonus = m.bonus,
                        expirationTime = expTime,
                        remaining = rem,
                        spellId = spellId,
                    })
                    auraBonus = auraBonus + m.bonus
                    break
                end
            end
        end, true)

        if not ok then
            return GetCachedAuras(now)
        end
    end

    return found, auraBonus
end

local function ReadItemCooldown(itemID)
    if not itemID or not C_Container or not C_Container.GetItemCooldown then return 0 end
    if InCombatLockdown and InCombatLockdown() then return nil end

    local ok, start, duration, enable = pcall(C_Container.GetItemCooldown, itemID)
    if not ok or IsSecret(start) or IsSecret(duration) or IsSecret(enable) then
        return nil
    end
    if enable == 1 and start and duration and duration > 1.5 then
        local rem = (start + duration) - GetTime()
        if rem > 0 then return rem end
    end
    return 0
end

local function ScanCooldowns()
    if InCombatLockdown and InCombatLockdown() then
        return snapshot.cooldowns or {}
    end

    local cds = {}

    local tracked = {
        { name = "Fishing Rack / Camp (1h)", itemID = 279965, group = "CAMPING" },
        { name = "Fishing Hut / Camp (1h)",  itemID = 279966, group = "CAMPING" },
        { name = "Wide-Brimmed Fishing Hat", itemID = 259846, group = "LURE_HAT" },
        { name = "Surfer Shoes (Water Walk)",itemID = 276274, group = "UTILITY" },
        { name = "Hook of the Master Angler",itemID = 19979,  group = "UTILITY" },
    }

    for _, t in ipairs(tracked) do
        local owned = (C_Item.GetItemCount(t.itemID, false) or 0) > 0
            or (GetInventoryItemID("player", 1) == t.itemID)
            or (GetInventoryItemID("player", 8) == t.itemID)
            or (GetInventoryItemID("player", 13) == t.itemID)
            or (GetInventoryItemID("player", 14) == t.itemID)

        if owned then
            local rem = ReadItemCooldown(t.itemID)
            if rem ~= nil then
                table.insert(cds, {
                    name = t.name,
                    itemID = t.itemID,
                    group = t.group,
                    remaining = rem,
                })
            end
        end
    end

    if LuckyCatchDB and LuckyCatchDB.cooldowns and LuckyCatchDB.cooldowns.dedicatedStudyUntil then
        local rem = LuckyCatchDB.cooldowns.dedicatedStudyUntil - time()
        if rem > 0 then
            table.insert(cds, {
                name = "Dedicated Study (Legacy)",
                group = "LEGACY",
                remaining = rem,
            })
        end
    end

    return cds
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function ST:Refresh()
    local base, maxSkill, modifier = ReadProfessionSkill()
    local poleID, poleName, poleBonus, hasLine = InspectEquippedPole()
    local lureName, lureBonus, lureRemaining = InspectActiveLure(poleID ~= nil)
    local auras, auraBonus = ScanFishingAuras()

    local detectedExtras = poleBonus + (hasLine and 5 or 0) + lureBonus + auraBonus
    local effectiveModifier = math.max(modifier, detectedExtras)

    snapshot = {
        base = base,
        max = maxSkill,
        modifier = modifier,
        poleID = poleID,
        poleName = poleName,
        poleBonus = poleBonus,
        hasEterniumLine = hasLine,
        lureName = lureName,
        lureBonus = lureBonus,
        lureRemaining = lureRemaining,
        activeAuras = auras,
        auraBonus = auraBonus,
        total = base + effectiveModifier,
        cooldowns = ScanCooldowns(),
    }

    if NS.Fire then
        NS:Fire("SKILL_UPDATED", snapshot)
    end
    return snapshot
end

function ST:GetSnapshot()
    return snapshot
end

function ST:GetRecommendedLure(zoneInfo)
    if not zoneInfo or not zoneInfo.noMissSkill then return nil end
    if not NS.EnhancementsDB or not NS.EnhancementsDB.Lures then return nil end
    local deficit = zoneInfo.noMissSkill - (snapshot.total - snapshot.lureBonus)
    if deficit <= 0 then return nil end

    local bestFit, highestAvailable = nil, nil
    for _, lure in ipairs(NS.EnhancementsDB.Lures) do
        if lure.itemID and snapshot.base >= (lure.reqSkill or 1) then
            local count = C_Item.GetItemCount(lure.itemID, false) or 0
            if count > 0 then
                local candidate = { name = lure.name, itemID = lure.itemID, bonus = lure.bonus, count = count }
                if not highestAvailable or candidate.bonus > highestAvailable.bonus then
                    highestAvailable = candidate
                end
                if candidate.bonus >= deficit and (not bestFit or candidate.bonus < bestFit.bonus) then
                    bestFit = candidate
                end
            end
        end
    end

    return bestFit or highestAvailable
end

function ST:GetOwnedCount(itemID)
    if not itemID then return 0 end
    local inBags = C_Item.GetItemCount(itemID, false) or 0
    local equipped = 0
    for slot = 1, 19 do
        if GetInventoryItemID("player", slot) == itemID then
            equipped = equipped + 1
        end
    end
    return inBags + equipped, equipped > 0
end

---------------------------------------------------------------------------
-- Reactive Event & Periodic Timer Updates
---------------------------------------------------------------------------
local f = CreateFrame("Frame")
f:RegisterEvent("SKILL_LINES_CHANGED")
f:RegisterEvent("UNIT_INVENTORY_CHANGED")
f:RegisterEvent("UNIT_AURA")
f:RegisterEvent("SPELL_UPDATE_COOLDOWN")
f:RegisterEvent("UNIT_SPELLCAST_SUCCEEDED")
f:RegisterEvent("PLAYER_REGEN_ENABLED")

f:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if (event == "UNIT_INVENTORY_CHANGED" or event == "UNIT_AURA") and unit ~= "player" then
        return
    end
    if event == "UNIT_AURA" and AreAurasRestricted() then
        return
    end
    if event == "UNIT_SPELLCAST_SUCCEEDED" and unit == "player" then
        if not IsSecret(spellID) and C_Spell and C_Spell.GetSpellName then
            local spellName = C_Spell.GetSpellName(spellID)
            if not IsSecret(spellName) and spellName == "Dedicated Study" and LuckyCatchDB then
                LuckyCatchDB.cooldowns = LuckyCatchDB.cooldowns or {}
                LuckyCatchDB.cooldowns.dedicatedStudyUntil = time() + 82800
            end
        end
    end
    ST:Refresh()
end)

C_Timer.NewTicker(1, function()
    if snapshot.lureRemaining > 0 or #snapshot.activeAuras > 0 or #snapshot.cooldowns > 0 then
        ST:Refresh()
    end
end)