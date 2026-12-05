local _, NS = ...

local CL = {}
NS.CatchLogger = CL

local MONEY_SLOT_TYPE = (Enum and Enum.LootSlotType and Enum.LootSlotType.Money) or LOOT_SLOT_MONEY or 2
local MAX_FISHING_CAP = 300

-- Built-in Classic & WoW: Forever fishing containers
-- (Any other itemID you fish up is ALSO recognized automatically via HasBeenFished!)
local KNOWN_CONTAINERS = {
    -- Clams
    [5523]   = true, -- Small Barnacled Clam
    [5524]   = true, -- Thick-shelled Clam
    [7973]   = true, -- Big-mouth Clam
    [15874]  = true, -- Soft-shelled Clam
    -- Trunks, Crates & Chests
    [21113]  = true, -- Watertight Trunk
    [21150]  = true, -- Iron Bound Trunk
    [21228]  = true, -- Mithril Bound Trunk
    [20708]  = true, -- Tightly Sealed Trunk
    [6354]   = true, -- Small Locked Chest
    [6355]   = true, -- Sturdy Locked Chest
    [6356]   = true, -- Battered Chest
    [13874]  = true, -- Heavy Crate
    -- Bloated Fish
    [6643]   = true, -- Bloated Smallfish
    [6645]   = true, -- Bloated Mud Snapper
    [6647]   = true, -- Bloated Catfish
    [13881]  = true, -- Bloated Redgill
    [13891]  = true, -- Bloated Salmon
    [21162]  = true, -- Bloated Oily Blackmouth
    [21163]  = true, -- Bloated Firefin Snapper
    [21164]  = true, -- Bloated Rockscale Cod
    [21243]  = true, -- Bloated Mightfish
}

local session = {
    startedAt = nil,
    casts = 0,
    escapes = 0,
    openedCount = 0,
    coinCopper = 0,
    totalItems = 0,
    totalValue = 0,
    skillUps = 0,
    items = {}, -- [itemID] = { itemID = N, name = str, count = N, value = copper }
}

local lootLoggedForCurrentWindow = false
local lastEscapeTime = 0
local lastCatchTime = 0
local pendingContainer = nil -- { itemID = N, name = str, bag = N, slot = N, ts = GetTime() }

---------------------------------------------------------------------------
-- Helpers: DB, Per-Character Skill Progress & Money Parsing
---------------------------------------------------------------------------
local function EnsureContainerDB()
    if not LuckyCatchDB then return nil end
    LuckyCatchDB.containers = LuckyCatchDB.containers or {}
    return LuckyCatchDB.containers
end

local function GetCharKey()
    local name = UnitName and UnitName("player") or "Unknown"
    local realm = GetRealmName and GetRealmName() or "Realm"
    return name .. "-" .. realm
end

local function EnsureCharSkillDB()
    if not LuckyCatchDB then return nil end
    LuckyCatchDB.skillProgress = LuckyCatchDB.skillProgress or {}
    local key = GetCharKey()
    local data = LuckyCatchDB.skillProgress[key]
    if not data then
        data = {
            lastBase = 0,
            catchesSinceLastUp = 0,
            totalUps = 0,
            totalCatchesForUps = 0,
            history = {}, -- newest first, up to 15 entries
        }
        LuckyCatchDB.skillProgress[key] = data
    else
        data.lastBase = data.lastBase or 0
        data.catchesSinceLastUp = data.catchesSinceLastUp or 0
        data.totalUps = data.totalUps or 0
        data.totalCatchesForUps = data.totalCatchesForUps or 0
        data.history = data.history or {}
    end
    return data
end

local function EstimateCatchesForSkill(skill)
    if not skill or skill < 75 then return 1 end
    return math.max(1, math.floor((skill - 75) / 20) + 2)
end

local function EstimateCatchesBetween(fromSkill, toSkill, catchesAlreadyDone)
    if not fromSkill or not toSkill or fromSkill >= toSkill then return 0 end
    local total = 0
    for s = fromSkill, toSkill - 1 do
        total = total + EstimateCatchesForSkill(s)
    end
    return math.max(0, total - (catchesAlreadyDone or 0))
end

local function HasBeenFished(itemID)
    if not itemID then return false end
    if session.items and session.items[itemID] then return true end
    if LuckyCatchDB and LuckyCatchDB.catches and LuckyCatchDB.catches.zones then
        for _, zData in pairs(LuckyCatchDB.catches.zones) do
            if zData.items and zData.items[itemID] and zData.items[itemID] > 0 then
                return true
            end
        end
    end
    return false
end

local function IsFishingContainer(itemID, itemName)
    if not itemID then return false end
    if KNOWN_CONTAINERS[itemID] then return true end
    if HasBeenFished(itemID) then return true end
    if type(itemName) == "string" and itemName ~= "" then
        local lower = itemName:lower()
        if lower:find("clam", 1, true)
            or lower:find("trunk", 1, true)
            or lower:find("bloated ", 1, true)
            or lower:find("bottles and baubles", 1, true)
            or lower:find("waterlogged", 1, true)
            or lower:find("adventure chest", 1, true)
        then
            return true
        end
    end
    return false
end

local function ExtractItemName(itemID, hyperlink)
    if itemID and C_Item and C_Item.GetItemInfo then
        local name = C_Item.GetItemInfo(itemID)
        if name then return name end
    end
    if type(hyperlink) == "string" then
        local linkName = hyperlink:match("%[(.-)%]")
        if linkName then return linkName end
    end
    return itemID and ("Item " .. tostring(itemID)) or "Container"
end

local function ParseMoneyText(text)
    if type(text) ~= "string" or text == "" then return 0 end
    local copper = 0

    local g = tonumber(text:match("(%d+)%s*[Gg]old"))
    local s = tonumber(text:match("(%d+)%s*[Ss]ilver"))
    local c = tonumber(text:match("(%d+)%s*[Cc]opper"))
    if g then copper = copper + (g * 10000) end
    if s then copper = copper + (s * 100) end
    if c then copper = copper + c end

    if copper == 0 then
        if GOLD_AMOUNT then
            local lg = tonumber(text:match(GOLD_AMOUNT:gsub("%%d", "(%%d+)")))
            if lg then copper = copper + (lg * 10000) end
        end
        if SILVER_AMOUNT then
            local ls = tonumber(text:match(SILVER_AMOUNT:gsub("%%d", "(%%d+)")))
            if ls then copper = copper + (ls * 100) end
        end
        if COPPER_AMOUNT then
            local lc = tonumber(text:match(COPPER_AMOUNT:gsub("%%d", "(%%d+)")))
            if lc then copper = copper + lc end
        end
    end

    return copper
end

local function RememberContainerFromSlot(bag, slot)
    if not bag or not slot or not C_Container or not C_Container.GetContainerItemInfo then return end
    local info = C_Container.GetContainerItemInfo(bag, slot)
    if not info or not info.itemID then return end

    local name = ExtractItemName(info.itemID, info.hyperlink)
    if IsFishingContainer(info.itemID, name) then
        pendingContainer = {
            itemID = info.itemID,
            name = name,
            bag = bag,
            slot = slot,
            ts = GetTime(),
        }
    end
end

local function ResolveActiveContainer()
    local now = GetTime()

    if C_Container and C_Container.GetContainerNumSlots and C_Container.GetContainerItemInfo then
        for bag = 0, 4 do
            local slots = C_Container.GetContainerNumSlots(bag) or 0
            for slot = 1, slots do
                local info = C_Container.GetContainerItemInfo(bag, slot)
                if info and info.isLocked and info.itemID then
                    local name = ExtractItemName(info.itemID, info.hyperlink)
                    if IsFishingContainer(info.itemID, name) then
                        return { itemID = info.itemID, name = name }
                    end
                end
            end
        end
    end

    if pendingContainer and (now - pendingContainer.ts) <= 2.5 then
        return { itemID = pendingContainer.itemID, name = pendingContainer.name }
    end

    return nil
end

local function IsWorldSourceLoot()
    if not GetLootSourceInfo then return false end
    local guid = GetLootSourceInfo(1)
    if type(guid) == "string" then
        if guid:find("^Creature%-") or guid:find("^GameObject%-") or guid:find("^Vehicle%-") then
            return true
        end
    end
    return false
end

---------------------------------------------------------------------------
-- Public API
---------------------------------------------------------------------------
function CL:ResetSession()
    session = {
        startedAt = nil,
        casts = 0,
        escapes = 0,
        openedCount = 0,
        coinCopper = 0,
        totalItems = 0,
        totalValue = 0,
        skillUps = 0,
        items = {},
    }
    NS:Fire("SESSION_UPDATED", self:GetSessionSummary())
end

function CL:RecalculateSessionValues(silent)
    local total = session.coinCopper or 0
    for itemID, entry in pairs(session.items) do
        local unitPrice = (NS.Pricing and NS.Pricing:GetItemPrice(itemID)) or 0
        entry.value = unitPrice * (entry.count or 0)
        total = total + entry.value
    end
    session.totalValue = total
    if not silent then
        NS:Fire("SESSION_UPDATED", self:GetSessionSummary())
    end
end

function CL:GetSessionSummary()
    local elapsed = session.startedAt and math.max(1, GetTime() - session.startedAt) or 0
    local gph = (elapsed >= 10) and math.floor((session.totalValue / elapsed) * 3600) or 0
    local escapeRate = (session.casts > 0) and ((session.escapes / session.casts) * 100) or 0

    return {
        startedAt = session.startedAt,
        elapsed = elapsed,
        casts = session.casts,
        escapes = session.escapes,
        escapeRate = escapeRate,
        openedCount = session.openedCount,
        coinCopper = session.coinCopper,
        totalItems = session.totalItems,
        totalValue = session.totalValue,
        goldPerHour = gph,
        skillUps = session.skillUps,
        items = session.items,
    }
end

function CL:GetSkillProgress()
    local st = NS.SkillTracker and NS.SkillTracker:GetSnapshot() or {}
    local base = st.base or 0
    local maxSkill = st.max or 0
    local data = EnsureCharSkillDB()

    if data and base > 0 and data.lastBase == 0 then
        data.lastBase = base
    end

    local catchesSince = data and data.catchesSinceLastUp or 0
    local totalUps = data and data.totalUps or 0
    local totalCatchesForUps = data and data.totalCatchesForUps or 0
    local avgPerUp = (totalUps > 0) and (totalCatchesForUps / totalUps) or nil

    local estNext = EstimateCatchesForSkill(base)
    local isMaxed = (base >= MAX_FISHING_CAP)
    local isAtRankCap = (base > 0 and maxSkill > 0 and base >= maxSkill and maxSkill < MAX_FISHING_CAP)

    local capAdvice = nil
    if isAtRankCap then
        if maxSkill <= 75 then
            capAdvice = "Capped at 75! Visit a Fishing Trainer (Journeyman)."
        elseif maxSkill <= 150 then
            capAdvice = "Capped at 150! Buy Expert book from Old Man Heming (Booty Bay)."
        elseif maxSkill <= 225 then
            capAdvice = "Capped at 225! Complete Nat Pagle's Artisan quest (Dustwallow)."
        else
            capAdvice = "Capped at " .. maxSkill .. "! Visit a Fishing Trainer."
        end
    end

    return {
        base = base,
        max = maxSkill,
        targetMax = MAX_FISHING_CAP,
        isMaxed = isMaxed,
        isAtRankCap = isAtRankCap,
        capAdvice = capAdvice,
        catchesSinceLastUp = catchesSince,
        estNextCatches = estNext,
        estToRankCap = (maxSkill > base) and EstimateCatchesBetween(base, maxSkill, catchesSince) or 0,
        estToMax = (MAX_FISHING_CAP > base) and EstimateCatchesBetween(base, MAX_FISHING_CAP, catchesSince) or 0,
        sessionUps = session.skillUps or 0,
        totalUps = totalUps,
        avgCatchesPerUp = avgPerUp,
        history = (data and data.history) or {},
    }
end

function CL:GetAllTimeEscapes()
    if not LuckyCatchDB or not LuckyCatchDB.catches then return 0, 0 end
    local totalEscapes = LuckyCatchDB.catches.totalEscapes or 0
    local totalCasts = LuckyCatchDB.catches.totalCasts or 0
    local rate = (totalCasts > 0) and ((totalEscapes / totalCasts) * 100) or 0
    return totalEscapes, rate
end

function CL:GetObservedRate(zoneKey, itemID)
    if not LuckyCatchDB or not LuckyCatchDB.catches or not zoneKey or not itemID then
        return nil, 0, 0
    end
    local zData = LuckyCatchDB.catches.zones[zoneKey]
    if not zData or not zData.casts or zData.casts == 0 then
        return nil, 0, 0
    end
    local count = (zData.items and zData.items[itemID]) or 0
    return (count / zData.casts) * 100, count, zData.casts
end

function CL:GetContainerStats()
    local db = EnsureContainerDB()
    local out = {}
    if not db then return out end

    for containerID, data in pairs(db) do
        if data.opened and data.opened > 0 then
            local totalVal = data.totalCopper or 0
            local drops = {}

            for lootID, qty in pairs(data.items or {}) do
                local unitPrice = (NS.Pricing and NS.Pricing:GetItemPrice(lootID)) or 0
                local lineVal = unitPrice * qty
                totalVal = totalVal + lineVal

                local name = (NS.FishByID and NS.FishByID[lootID] and NS.FishByID[lootID].name)
                    or (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(lootID))
                    or ("Item " .. tostring(lootID))

                table.insert(drops, {
                    itemID = lootID,
                    name = name,
                    count = qty,
                    rate = (qty / data.opened) * 100,
                    value = lineVal,
                })
            end

            table.sort(drops, function(a, b)
                if a.rate ~= b.rate then return a.rate > b.rate end
                return a.name < b.name
            end)

            local cName = data.name
                or (NS.FishByID and NS.FishByID[containerID] and NS.FishByID[containerID].name)
                or (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(containerID))
                or ("Container " .. tostring(containerID))

            table.insert(out, {
                itemID = containerID,
                name = cName,
                opened = data.opened,
                totalCopper = data.totalCopper or 0,
                avgCopper = math.floor((data.totalCopper or 0) / data.opened + 0.5),
                totalValue = totalVal,
                avgValue = math.floor(totalVal / data.opened + 0.5),
                drops = drops,
            })
        end
    end

    table.sort(out, function(a, b)
        if a.opened ~= b.opened then return a.opened > b.opened end
        return a.name < b.name
    end)

    return out
end

---------------------------------------------------------------------------
-- Recording Functions
---------------------------------------------------------------------------
local function GetOrCreateZoneBucket()
    local zoneInfo = NS:GetCurrentZoneInfo()
    local zoneKey = (zoneInfo.zoneKey and zoneInfo.zoneKey ~= "") and zoneInfo.zoneKey or "Unknown"

    local zBucket = LuckyCatchDB.catches.zones[zoneKey]
    if not zBucket then
        zBucket = { casts = 0, escapes = 0, items = {} }
        LuckyCatchDB.catches.zones[zoneKey] = zBucket
    else
        zBucket.casts = zBucket.casts or 0
        zBucket.escapes = zBucket.escapes or 0
        zBucket.items = zBucket.items or {}
    end

    return zoneKey, zBucket
end

local function RecordSkillIncrease(newSkill, fromChat)
    if not newSkill or newSkill <= 0 then return end
    local data = EnsureCharSkillDB()
    if not data then return end

    if data.lastBase == 0 then
        data.lastBase = newSkill
        return
    end

    if newSkill <= data.lastBase then
        return
    end

    local delta = newSkill - data.lastBase
    data.lastBase = newSkill

    if delta > 5 then
        data.catchesSinceLastUp = 0
        return
    end

    local now = GetTime()
    local fromFishing = (now - lastCatchTime) <= 6
    local catchesUsed = data.catchesSinceLastUp or 0

    if fromFishing or fromChat then
        if catchesUsed == 0 and fromFishing then
            catchesUsed = 1
        end
        if catchesUsed > 0 then
            data.totalUps = (data.totalUps or 0) + delta
            data.totalCatchesForUps = (data.totalCatchesForUps or 0) + catchesUsed
        end

        local zoneInfo = NS:GetCurrentZoneInfo()
        table.insert(data.history, 1, {
            skill = newSkill,
            catches = catchesUsed,
            zone = zoneInfo and zoneInfo.name or "Unknown",
            source = fromFishing and "Fishing" or "Other",
            ts = time(),
        })
        while #data.history > 15 do
            table.remove(data.history)
        end

        data.catchesSinceLastUp = 0
        session.skillUps = (session.skillUps or 0) + delta
    else
        data.catchesSinceLastUp = 0
    end

    NS:Fire("SESSION_UPDATED", CL:GetSessionSummary())
end

local function RecordFishEscaped()
    local now = GetTime()
    if (now - lastEscapeTime) < 0.5 then return end
    lastEscapeTime = now

    if not session.startedAt then
        session.startedAt = now
    end

    local _, zBucket = GetOrCreateZoneBucket()

    LuckyCatchDB.catches.totalCasts = (LuckyCatchDB.catches.totalCasts or 0) + 1
    LuckyCatchDB.catches.totalEscapes = (LuckyCatchDB.catches.totalEscapes or 0) + 1
    zBucket.casts = zBucket.casts + 1
    zBucket.escapes = zBucket.escapes + 1

    session.casts = session.casts + 1
    session.escapes = session.escapes + 1

    NS:Fire("SESSION_UPDATED", CL:GetSessionSummary())
end

local function RecordFishingLoot()
    if lootLoggedForCurrentWindow or not IsFishingLoot() then return end

    local numItems = GetNumLootItems()
    if not numItems or numItems == 0 then return end
    lootLoggedForCurrentWindow = true
    lastCatchTime = GetTime()

    if not session.startedAt then
        session.startedAt = lastCatchTime
    end

    local _, zBucket = GetOrCreateZoneBucket()

    LuckyCatchDB.catches.totalCasts = (LuckyCatchDB.catches.totalCasts or 0) + 1
    zBucket.casts = zBucket.casts + 1
    session.casts = session.casts + 1

    local st = NS.SkillTracker and NS.SkillTracker:GetSnapshot()
    local sData = EnsureCharSkillDB()
    if sData and st and st.base and st.base > 0 and st.base < MAX_FISHING_CAP and st.base < (st.max or MAX_FISHING_CAP) then
        if sData.lastBase == 0 then sData.lastBase = st.base end
        sData.catchesSinceLastUp = (sData.catchesSinceLastUp or 0) + 1
    end

    for slot = 1, numItems do
        local link = GetLootSlotLink(slot)
        local _, name, qty = GetLootSlotInfo(slot)
        qty = (qty and qty > 0) and qty or 1

        if link then
            local itemID = tonumber(link:match("item:(%d+)"))
            if itemID then
                if name then
                    NS:RegisterDiscoveredItem(name, itemID)
                end

                local unitPrice = NS.Pricing:GetItemPrice(itemID) or 0
                local lineValue = unitPrice * qty

                zBucket.items[itemID] = (zBucket.items[itemID] or 0) + qty

                session.totalItems = session.totalItems + qty
                session.totalValue = session.totalValue + lineValue

                local entry = session.items[itemID]
                if not entry then
                    entry = { itemID = itemID, name = name or ("Item " .. itemID), count = 0, value = 0 }
                    session.items[itemID] = entry
                end
                entry.count = entry.count + qty
                entry.value = entry.value + lineValue
            end
        end
    end

    NS:Fire("SESSION_UPDATED", CL:GetSessionSummary())
end

local function RecordContainerLoot()
    if lootLoggedForCurrentWindow or IsFishingLoot() then return end
    if IsWorldSourceLoot() then return end

    local numItems = GetNumLootItems()
    if not numItems or numItems == 0 then return end

    local container = ResolveActiveContainer()
    if not container then return end

    lootLoggedForCurrentWindow = true
    pendingContainer = nil

    local openedCoin = 0
    local lootedItems = {}

    for slot = 1, numItems do
        local slotType = GetLootSlotType and GetLootSlotType(slot)
        local link = GetLootSlotLink(slot)
        local _, name, qty = GetLootSlotInfo(slot)

        if slotType == MONEY_SLOT_TYPE or (not link and (not qty or qty == 0)) then
            openedCoin = openedCoin + ParseMoneyText(name)
        elseif link then
            qty = (qty and qty > 0) and qty or 1
            local itemID = tonumber(link:match("item:(%d+)"))
            if itemID then
                if name then
                    NS:RegisterDiscoveredItem(name, itemID)
                end
                table.insert(lootedItems, {
                    itemID = itemID,
                    name = name or ExtractItemName(itemID, link),
                    qty = qty,
                })
            end
        end
    end

    local cDB = EnsureContainerDB()
    if cDB then
        local bucket = cDB[container.itemID]
        if not bucket then
            bucket = { name = container.name, opened = 0, totalCopper = 0, items = {} }
            cDB[container.itemID] = bucket
        end
        bucket.name = container.name or bucket.name
        bucket.opened = (bucket.opened or 0) + 1
        bucket.totalCopper = (bucket.totalCopper or 0) + openedCoin
        bucket.items = bucket.items or {}

        for _, drop in ipairs(lootedItems) do
            bucket.items[drop.itemID] = (bucket.items[drop.itemID] or 0) + drop.qty
        end
    end

    local sessEntry = session.items[container.itemID]
    if sessEntry and sessEntry.count > 0 then
        local prevUnitVal = math.floor((sessEntry.value / sessEntry.count) + 0.5)
        sessEntry.count = sessEntry.count - 1
        sessEntry.value = math.max(0, sessEntry.value - prevUnitVal)
        session.totalValue = math.max(0, session.totalValue - prevUnitVal)
        session.totalItems = math.max(0, session.totalItems - 1)
        if sessEntry.count <= 0 then
            session.items[container.itemID] = nil
        end

        session.openedCount = (session.openedCount or 0) + 1

        if openedCoin > 0 then
            session.coinCopper = (session.coinCopper or 0) + openedCoin
            session.totalValue = session.totalValue + openedCoin
        end

        for _, drop in ipairs(lootedItems) do
            local unitPrice = NS.Pricing:GetItemPrice(drop.itemID) or 0
            local lineValue = unitPrice * drop.qty

            session.totalItems = session.totalItems + drop.qty
            session.totalValue = session.totalValue + lineValue

            local entry = session.items[drop.itemID]
            if not entry then
                entry = { itemID = drop.itemID, name = drop.name, count = 0, value = 0 }
                session.items[drop.itemID] = entry
            end
            entry.count = entry.count + drop.qty
            entry.value = entry.value + lineValue
        end
    end

    NS:Fire("SESSION_UPDATED", CL:GetSessionSummary())
end

local function IsEscapeMessage(msg)
    if type(msg) ~= "string" or msg == "" then return false end
    if ERR_FISH_ESCAPED and msg == ERR_FISH_ESCAPED then return true end
    local lower = msg:lower()
    return lower:find("fish got away", 1, true) ~= nil
        or lower:find("fish escaped", 1, true) ~= nil
end

local function ParseFishingSkillUpMessage(msg)
    if type(msg) ~= "string" or msg == "" then return nil end
    local lower = msg:lower()
    if not lower:find("fishing", 1, true) then return nil end
    local newRank = tonumber(lower:match("fishing.-(%d+)"))
    return newRank
end

---------------------------------------------------------------------------
-- Hooks & Events
---------------------------------------------------------------------------
if C_Container and C_Container.UseContainerItem then
    hooksecurefunc(C_Container, "UseContainerItem", function(bag, slot)
        RememberContainerFromSlot(bag, slot)
        if GetNumLootItems() == 0 then
            lootLoggedForCurrentWindow = false
        end
    end)
end

NS:RegisterCallback("SKILL_UPDATED", function(st)
    if st and st.base and st.base > 0 then
        RecordSkillIncrease(st.base, false)
    end
end)

local f = CreateFrame("Frame")
f:RegisterEvent("LOOT_READY")
f:RegisterEvent("LOOT_OPENED")
f:RegisterEvent("LOOT_CLOSED")
f:RegisterEvent("ITEM_LOCK_CHANGED")
f:RegisterEvent("CHAT_MSG_SKILL")
f:RegisterEvent("UI_INFO_MESSAGE")
f:RegisterEvent("UI_ERROR_MESSAGE")
f:RegisterEvent("CHAT_MSG_SYSTEM")

f:SetScript("OnEvent", function(_, event, arg1, arg2)
    if event == "LOOT_READY" or event == "LOOT_OPENED" then
        if IsFishingLoot() then
            RecordFishingLoot()
        else
            RecordContainerLoot()
        end
    elseif event == "LOOT_CLOSED" then
        lootLoggedForCurrentWindow = false
        pendingContainer = nil
    elseif event == "ITEM_LOCK_CHANGED" then
        if type(arg1) == "number" and type(arg2) == "number" then
            RememberContainerFromSlot(arg1, arg2)
        end
    elseif event == "CHAT_MSG_SKILL" then
        local newRank = ParseFishingSkillUpMessage(arg1)
        if newRank then
            RecordSkillIncrease(newRank, true)
        end
    elseif event == "UI_INFO_MESSAGE" or event == "UI_ERROR_MESSAGE" then
        local msg = (type(arg2) == "string" and arg2) or (type(arg1) == "string" and arg1)
        if IsEscapeMessage(msg) then
            RecordFishEscaped()
        end
    elseif event == "CHAT_MSG_SYSTEM" then
        if IsEscapeMessage(arg1) then
            RecordFishEscaped()
        end
    end
end)