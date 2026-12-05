local _, NS = ...

local Pricing = {}
NS.Pricing = Pricing

local CALLER_ID = "LuckyCatch"
local priceCache = {}
local CACHE_TTL = 15 -- seconds

function Pricing:ClearCache()
    wipe(priceCache)
end

function Pricing:HasAuctionator()
    return Auctionator and Auctionator.API and Auctionator.API.v1 and true or false
end

function Pricing:GetMode()
    if LuckyCatchDB and LuckyCatchDB.priceMode == "vendor" then
        return "vendor"
    end
    return "ah"
end

function Pricing:IsVendorMode()
    return self:GetMode() == "vendor"
end

function Pricing:GetModeLabel()
    return self:IsVendorMode() and "Vendor" or "AH"
end

function Pricing:SetMode(mode)
    mode = (mode == "vendor") and "vendor" or "ah"
    if LuckyCatchDB then
        LuckyCatchDB.priceMode = mode
    end
    self:ClearCache()

    if NS.CatchLogger and NS.CatchLogger.RecalculateSessionValues then
        NS.CatchLogger:RecalculateSessionValues(true)
    end

    NS:Fire("PRICE_MODE_UPDATED", mode)
    NS:Print("Price source switched to |cffffd100" .. (mode == "vendor" and "Vendor Sell Prices" or "Auctionator (AH) Prices") .. "|r.")
end

function Pricing:ToggleMode()
    self:SetMode(self:IsVendorMode() and "ah" or "vendor")
end

function Pricing:GetItemPrice(itemID)
    if not itemID then return nil, "Unknown ID" end

    local now = GetTime()
    local cached = priceCache[itemID]
    if cached and (now - cached.ts) < CACHE_TTL then
        return cached.price, cached.source
    end

    local price, source = nil, "None"
    local isCachedItem = false

    if self:IsVendorMode() then
        local itemName, _, _, _, _, _, _, _, _, _, vendorPrice = C_Item.GetItemInfo(itemID)
        isCachedItem = (itemName ~= nil)
        if vendorPrice and vendorPrice > 0 then
            price, source = vendorPrice, "Vendor"
        else
            source = "Vendor"
        end
    else
        -- 1. Auctionator v1 API (Primary)
        if self:HasAuctionator() then
            local ok, ahPrice = pcall(Auctionator.API.v1.GetAuctionPriceByItemID, CALLER_ID, itemID)
            if ok and ahPrice and ahPrice > 0 then
                price, source = ahPrice, "AH"
            end
        end

        -- 2. Auctioneer fallback (if installed)
        if not price and AucAdvanced and AucAdvanced.API and AucAdvanced.API.GetMarketValue then
            local ok, aucPrice = pcall(AucAdvanced.API.GetMarketValue, "item:" .. itemID)
            if ok and aucPrice and aucPrice > 0 then
                price, source = math.floor(aucPrice), "AUC"
            end
        end

        -- 3. Vendor sell price fallback
        if not price then
            local itemName, _, _, _, _, _, _, _, _, _, vendorPrice = C_Item.GetItemInfo(itemID)
            isCachedItem = (itemName ~= nil)
            if vendorPrice and vendorPrice > 0 then
                price, source = vendorPrice, "Vendor"
            end
        end
    end

    -- Avoid caching nil while item data is still loading from the server
    if price or isCachedItem then
        priceCache[itemID] = { price = price, source = source, ts = now }
    end

    return price, source
end

-- Returns raw price, crafted/cooked price, and net delta (craft - raw)
function Pricing:GetFishValuation(fish)
    if not fish then return nil end

    local rawPrice, rawSource = self:GetItemPrice(fish.itemID)
    local craftPrice, craftSource = nil, nil
    local craftDelta = nil

    if fish.craftID then
        craftPrice, craftSource = self:GetItemPrice(fish.craftID)
        if rawPrice and craftPrice then
            craftDelta = craftPrice - rawPrice
        end
    end

    return {
        rawPrice = rawPrice,
        rawSource = rawSource,
        craftPrice = craftPrice,
        craftSource = craftSource,
        craftDelta = craftDelta,
    }
end

-- Returns sorted list of fish in a zone ordered by highest active price
function Pricing:GetZoneFishRanked(zoneInfo)
    local rows = {}
    if not zoneInfo or not zoneInfo.fish then return rows end

    for _, key in ipairs(zoneInfo.fish) do
        local fish = NS.FishByKey[key]
        if fish then
            local val = self:GetFishValuation(fish)
            local status = NS.TimeWindows:GetFishStatus(fish)
            table.insert(rows, {
                fish = fish,
                valuation = val,
                status = status,
                sortPrice = (val and val.rawPrice) or 0,
            })
        end
    end

    table.sort(rows, function(a, b)
        if a.status.priority ~= b.status.priority then
            return a.status.priority > b.status.priority
        end
        return a.sortPrice > b.sortPrice
    end)

    return rows
end