local _, NS = ...

local Enc = {}
NS.Encyclopedia = Enc

local DEFAULT_W, DEFAULT_H = 780, 580
local MIN_W, MIN_H = 620, 440
local MAX_W, MAX_H = 1200, 900

local ICON_FISHING = 136245 -- Trade_Fishing
local ICON_MAP     = 134269 -- INV_Misc_Map_01
local ICON_BOOK    = 133741 -- INV_Misc_Book_09
local ICON_CLOCK   = 134376 -- INV_Misc_PocketWatch_01
local ICON_COIN    = 133784 -- INV_Misc_Coin_01
local ICON_CHEST   = 132594 -- INV_Box_01

-- High-contrast WoW-native text colors
local COL_PARCHMENT = "|cffe2d8c4"
local COL_LABEL     = "|cffd4bc84"
local COL_MUTED     = "|cff9a9486"

local mainFrame
local scrollChild
local scrollFrame
local activeTab = 1
local activeFishFilter = "all"
local searchQuery = ""
local sortCol = "status" -- "name", "status", "skill", "raw", "craft"
local sortAsc = false
local selectedFishKey = nil

local tabButtons = {}
local filterBar
local filterButtons = {}
local searchBox
local colHeaderBar
local colHeaderBtns = {}
local detailPanel
local rowPool = {}
local guideScaleLabel
local hudScaleLabel
local priceModeBtn
local endSessionBtn

local TABS = {
    { id = 1, label = "Current Zone" },
    { id = 2, label = "All Fish & Prices" },
    { id = 3, label = "Enhancements & CDs" },
    { id = 4, label = "Hidden Spots" },
    { id = 5, label = "Session & Rates" },
}

local FISH_FILTERS = {
    { key = "all",       label = "All" },
    { key = "seasonal",  label = "Seasonal" },
    { key = "timegated", label = "Time-Gated" },
    { key = "economy",   label = "Economy" },
    { key = "buff_food", label = "Buff Food" },
    { key = "special",   label = "Special" },
    { key = "container", label = "Containers" },
}

---------------------------------------------------------------------------
-- Icon, Session, Scroll & Saved Layout Helpers
---------------------------------------------------------------------------
local function GetSafeIcon(itemID, spellID, fallback)
    if itemID then
        if C_Item and C_Item.GetItemIconByID then
            local tex = C_Item.GetItemIconByID(itemID)
            if tex then return tex end
        end
        if C_Item and C_Item.GetItemInfo then
            local tex = select(10, C_Item.GetItemInfo(itemID))
            if tex then return tex end
        end
    end
    if spellID and C_Spell and C_Spell.GetSpellTexture then
        local tex = C_Spell.GetSpellTexture(spellID)
        if tex then return tex end
    end
    return fallback or ICON_FISHING
end

local function EndCurrentSession()
    if not NS.CatchLogger then return end
    local ss = NS.CatchLogger:GetSessionSummary()
    if ss.casts > 0 then
        local durText = (ss.elapsed and ss.elapsed > 0) and NS:FormatDuration(ss.elapsed) or "0s"
        local openNote = (ss.openedCount and ss.openedCount > 0)
            and (", " .. ss.openedCount .. " boxes opened") or ""
        local skillNote = (ss.skillUps and ss.skillUps > 0)
            and (", +" .. ss.skillUps .. " Fishing") or ""
        NS:Print(string.format(
            "Session ended (%s) — %d casts, %d items, %d escaped (%.1f%%)%s%s | Value: %s (%s/hr)",
            durText,
            ss.casts,
            ss.totalItems,
            ss.escapes or 0,
            ss.escapeRate or 0,
            skillNote,
            openNote,
            NS:FormatMoney(ss.totalValue),
            NS:FormatMoney(ss.goldPerHour)
        ))
    end
    NS.CatchLogger:ResetSession()
end

local function HandleScrollWheel(delta)
    if not scrollFrame then return end
    local step = 44
    local cur = scrollFrame:GetVerticalScroll() or 0
    local maxScroll = scrollFrame:GetVerticalScrollRange() or 0
    local nextScroll = math.max(0, math.min(maxScroll, cur - (delta * step)))
    scrollFrame:SetVerticalScroll(nextScroll)
end

local function EnsureUIDefaults()
    if not LuckyCatchDB then return end
    LuckyCatchDB.ui = LuckyCatchDB.ui or {}
    local ui = LuckyCatchDB.ui
    if not ui.guideWidth  then ui.guideWidth  = DEFAULT_W end
    if not ui.guideHeight then ui.guideHeight = DEFAULT_H end
    if not ui.guideScale  then ui.guideScale  = 1.0 end
end

local function SaveLayout()
    if not LuckyCatchDB or not LuckyCatchDB.ui or not mainFrame then return end
    local ui = LuckyCatchDB.ui
    local point, _, relPoint, x, y = mainFrame:GetPoint()
    ui.guidePoint  = { point, "UIParent", relPoint, math.floor(x + 0.5), math.floor(y + 0.5) }
    ui.guideWidth  = math.floor(mainFrame:GetWidth() + 0.5)
    ui.guideHeight = math.floor(mainFrame:GetHeight() + 0.5)
end

local function RestoreLayout()
    if not mainFrame then return end
    EnsureUIDefaults()
    local ui = LuckyCatchDB and LuckyCatchDB.ui

    mainFrame:SetSize((ui and ui.guideWidth) or DEFAULT_W, (ui and ui.guideHeight) or DEFAULT_H)
    mainFrame:SetScale((ui and ui.guideScale) or 1.0)
    mainFrame:ClearAllPoints()
    local p = ui and ui.guidePoint
    if p and p[1] then
        mainFrame:SetPoint(p[1], UIParent, p[3] or "CENTER", p[4] or 0, p[5] or 0)
    else
        mainFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    end
end

local function UpdateScaleLabels()
    if guideScaleLabel then
        local gs = (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.guideScale) or 1.0
        guideScaleLabel:SetText(string.format("Guide:%d%%", math.floor(gs * 100 + 0.5)))
    end
    if hudScaleLabel and NS.HUD and NS.HUD.GetScale then
        hudScaleLabel:SetText(string.format("HUD:%d%%", math.floor(NS.HUD:GetScale() * 100 + 0.5)))
    end
    if priceModeBtn and NS.Pricing then
        priceModeBtn:SetText(NS.Pricing:IsVendorMode() and "Price: Vend" or "Price: AH")
    end
end

---------------------------------------------------------------------------
-- Fish Detail Inspector Panel (Bottom Box on Tabs 1 & 2)
---------------------------------------------------------------------------
local BLOCK_NAMES = {
    { key = "b00", label = "00-06" },
    { key = "b06", label = "06-12" },
    { key = "b12", label = "12-18" },
    { key = "b18", label = "18-00" },
}

local function FormatTimeBlockSummary(fish)
    local tw = NS.TimeWindows:GetSnapshot()
    local parts = {}
    for _, blk in ipairs(BLOCK_NAMES) do
        local rate = (fish.timeBlocks and fish.timeBlocks[blk.key]) or "normal"
        local isNow = (tw.blockKey == blk.key)
        local badge
        if rate == "peak" then
            badge = "|cff1eff00PEAK|r"
        elseif rate == "low" then
            badge = "|cffffff00Low|r"
        elseif rate == "none" then
            badge = "|cffff4444Off|r"
        else
            badge = "|cffffffffActive|r"
        end
        local prefix = isNow and "|cffffd100[" .. blk.label .. " NOW]:|r " or (COL_MUTED .. blk.label .. ":|r ")
        table.insert(parts, prefix .. badge)
    end
    return table.concat(parts, "   ")
end

local function UpdateDetailPanel(fish, zoneKey)
    if not detailPanel then return end
    if not fish then
        detailPanel.itemID = nil
        detailPanel.icon:SetTexture(ICON_FISHING)
        detailPanel.title:SetText("|cffffd100Select a fish above for full details|r")
        detailPanel.prices:SetText("")
        detailPanel.windows:SetText(COL_PARCHMENT .. "Click any row to inspect zones, 6-hour server-time windows, cooked profit, and notes.|r")
        detailPanel.zones:SetText("")
        detailPanel.notes:SetText("")
        return
    end

    local val = NS.Pricing:GetFishValuation(fish)
    local st  = NS.TimeWindows:GetFishStatus(fish)
    local srcTag = (val and val.rawSource) and (" |cff9a9486(" .. val.rawSource .. ")|r") or ""

    detailPanel.itemID = fish.itemID
    detailPanel.icon:SetTexture(GetSafeIcon(fish.itemID, nil, ICON_FISHING))

    local water = fish.waterType and (fish.waterType:sub(1, 1):upper() .. fish.waterType:sub(2)) or "Any"
    local seasonTag = (fish.season == "winter" and "Winter Only")
        or (fish.season == "summer" and "Summer Only")
        or "Year-Round"

    detailPanel.title:SetText(string.format("|cffffd100%s|r  [%s]  %s(Min %d • %s • %s)|r",
        fish.name, st.coloredLabel, COL_LABEL, fish.minSkill or 1, water, seasonTag))

    local priceStr = "Raw: " .. NS:FormatMoney(val and val.rawPrice) .. srcTag
    if fish.craftLabel then
        local craftStr = NS:FormatMoney(val and val.craftPrice)
        local deltaStr = ""
        if val and val.craftDelta then
            deltaStr = val.craftDelta >= 0
                and (" |cff1eff00(+" .. NS:FormatMoney(val.craftDelta) .. ")|r")
                or (" |cffff4444(-" .. NS:FormatMoney(math.abs(val.craftDelta)) .. ")|r")
        end
        priceStr = priceStr .. "   |   " .. COL_LABEL .. fish.craftLabel .. ":|r " .. craftStr .. deltaStr
    end
    detailPanel.prices:SetText(priceStr)

    detailPanel.windows:SetText(COL_LABEL .. "Windows:|r  " .. FormatTimeBlockSummary(fish))

    local zText = (fish.zones and #fish.zones > 0) and table.concat(fish.zones, ", ") or "Various"
    detailPanel.zones:SetText(COL_LABEL .. "Zones:|r " .. COL_PARCHMENT .. zText .. "|r")

    local noteParts = {}
    if zoneKey then
        local pct, cnt, casts = NS.CatchLogger:GetObservedRate(zoneKey, fish.itemID)
        if pct and casts > 0 then
            table.insert(noteParts, string.format("|cff1eff00Your Rate in %s: %.1f%% (%d/%d casts)|r", zoneKey, pct, cnt, casts))
        end
    end
    if fish.notes then
        table.insert(noteParts, COL_PARCHMENT .. fish.notes .. "|r")
    end
    detailPanel.notes:SetText(table.concat(noteParts, "   •   "))
end

---------------------------------------------------------------------------
-- Row Pool (Supports Both Clean Table Rows and Readable Card Rows)
---------------------------------------------------------------------------
local function ClearRows()
    for _, r in ipairs(rowPool) do
        r:Hide()
        r:ClearAllPoints()
        r.itemID = nil
        r.spellID = nil
        r.onClickFn = nil
        r.col1:SetText("")
        r.col2:SetText("")
        r.col3:SetText("")
        r.col4:SetText("")
        r.right:SetText("")
        r.sub:SetText("")
    end
end

local function AcquireRow(index)
    local r = rowPool[index]
    if not r then
        r = CreateFrame("Frame", nil, scrollChild, "BackdropTemplate")
        r:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
        r:EnableMouse(true)
        r:EnableMouseWheel(true)

        r.hl = r:CreateTexture(nil, "HIGHLIGHT")
        r.hl:SetAllPoints()
        r.hl:SetColorTexture(1, 0.82, 0, 0.10)

        -- Framed Icon Slot
        r.iconBorder = CreateFrame("Frame", nil, r, "BackdropTemplate")
        r.iconBorder:SetSize(26, 26)
        r.iconBorder:SetPoint("LEFT", r, "LEFT", 6, 0)
        r.iconBorder:SetBackdrop({
            bgFile   = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
            edgeSize = 8,
            insets   = { left = 1, right = 1, top = 1, bottom = 1 },
        })
        r.iconBorder:SetBackdropColor(0, 0, 0, 0.90)
        r.iconBorder:SetBackdropBorderColor(0.68, 0.56, 0.30, 0.90)

        r.icon = r.iconBorder:CreateTexture(nil, "ARTWORK")
        r.icon:SetPoint("TOPLEFT", r.iconBorder, "TOPLEFT", 2, -2)
        r.icon:SetPoint("BOTTOMRIGHT", r.iconBorder, "BOTTOMRIGHT", -2, 2)
        r.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        -- Right-chained Table Columns (zero overlap at any width)
        r.col4 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.col4:SetPoint("RIGHT", r, "RIGHT", -8, 0)
        r.col4:SetWidth(112)
        r.col4:SetJustifyH("RIGHT")
        r.col4:SetWordWrap(false)

        r.col3 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.col3:SetPoint("RIGHT", r.col4, "LEFT", -8, 0)
        r.col3:SetWidth(84)
        r.col3:SetJustifyH("RIGHT")
        r.col3:SetWordWrap(false)

        r.col2 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.col2:SetPoint("RIGHT", r.col3, "LEFT", -6, 0)
        r.col2:SetWidth(42)
        r.col2:SetJustifyH("CENTER")
        r.col2:SetWordWrap(false)

        r.col1 = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.col1:SetPoint("RIGHT", r.col2, "LEFT", -6, 0)
        r.col1:SetWidth(78)
        r.col1:SetJustifyH("CENTER")
        r.col1:SetWordWrap(false)

        -- Card-mode right text
        r.right = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.right:SetPoint("TOPRIGHT", r, "TOPRIGHT", -8, -6)
        r.right:SetJustifyH("RIGHT")

        -- Primary label
        r.left = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        r.left:SetPoint("TOPLEFT", r, "TOPLEFT", 38, -5)
        r.left:SetJustifyH("LEFT")

        -- High-contrast secondary text
        r.sub = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.sub:SetPoint("TOPLEFT", r.left, "BOTTOMLEFT", 0, -3)
        r.sub:SetPoint("RIGHT", r, "RIGHT", -10, 0)
        r.sub:SetJustifyH("LEFT")
        r.sub:SetWordWrap(true)

        r:SetScript("OnEnter", function(self)
            if self.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.itemID)
                GameTooltip:Show()
            elseif self.spellID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetSpellByID(self.spellID)
                GameTooltip:Show()
            end
        end)
        r:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)
        r:SetScript("OnMouseUp", function(self, button)
            if button == "LeftButton" and self.onClickFn then
                self.onClickFn()
            end
        end)
        r:SetScript("OnMouseWheel", function(_, delta)
            HandleScrollWheel(delta)
        end)

        rowPool[index] = r
    end
    r:Show()
    return r
end

local function NewBuilder()
    local contentWidth = math.max(520, math.floor((scrollFrame:GetWidth() or 700) - 4))
    scrollChild:SetWidth(contentWidth)

    local b = { idx = 0, y = -4, width = contentWidth }

    function b:Header(text)
        self.idx = self.idx + 1
        local r = AcquireRow(self.idx)
        r:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, self.y)
        r:SetWidth(self.width)
        r:SetHeight(24)
        r:SetBackdropColor(0.24, 0.19, 0.10, 0.90)
        r.iconBorder:Hide()

        r.left:ClearAllPoints()
        r.left:SetPoint("LEFT", r, "LEFT", 8, 0)
        r.left:SetWidth(self.width - 16)
        r.left:SetFontObject("GameFontNormal")
        r.left:SetWordWrap(false)
        r.left:SetText(text)

        self.y = self.y - 27
    end

    function b:FishTableHeader()
        self.idx = self.idx + 1
        local r = AcquireRow(self.idx)
        r:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, self.y)
        r:SetWidth(self.width)
        r:SetHeight(22)
        r:SetBackdropColor(0.16, 0.13, 0.08, 0.95)
        r.iconBorder:Hide()

        r.left:ClearAllPoints()
        r.left:SetPoint("LEFT", r, "LEFT", 38, 0)
        r.left:SetPoint("RIGHT", r.col1, "LEFT", -8, 0)
        r.left:SetFontObject("GameFontNormalSmall")
        r.left:SetWordWrap(false)
        r.left:SetText("Fish (Click row for details)")

        local rawHeader = (NS.Pricing and NS.Pricing:IsVendorMode()) and "Raw Vendor" or "Raw AH"
        r.col1:SetText("|cffffd100Window|r")
        r.col2:SetText("|cffffd100Min|r")
        r.col3:SetText("|cffffd100" .. rawHeader .. "|r")
        r.col4:SetText("|cffffd100Craft / Profit|r")

        self.y = self.y - 24
    end

    function b:FishRow(fish, val, status, isSelected, onClickFn)
        self.idx = self.idx + 1
        local r = AcquireRow(self.idx)
        r:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, self.y)
        r:SetWidth(self.width)
        r:SetHeight(32)

        r.itemID = fish.itemID
        r.onClickFn = onClickFn

        if isSelected then
            r:SetBackdropColor(0.36, 0.28, 0.12, 0.65)
        elseif self.idx % 2 == 0 then
            r:SetBackdropColor(1, 0.96, 0.88, 0.05)
        else
            r:SetBackdropColor(0, 0, 0, 0.28)
        end

        r.iconBorder:ClearAllPoints()
        r.iconBorder:SetSize(26, 26)
        r.iconBorder:SetPoint("LEFT", r, "LEFT", 6, 0)
        r.icon:SetTexture(GetSafeIcon(fish.itemID, nil, ICON_FISHING))
        r.iconBorder:Show()

        r.left:ClearAllPoints()
        r.left:SetPoint("LEFT", r, "LEFT", 38, 0)
        r.left:SetPoint("RIGHT", r.col1, "LEFT", -8, 0)
        r.left:SetFontObject("GameFontHighlight")
        r.left:SetWordWrap(false)
        r.left:SetText(fish.name)

        r.col1:SetText(status.coloredLabel)
        r.col2:SetText(COL_PARCHMENT .. tostring(fish.minSkill or 1) .. "|r")
        r.col3:SetText(NS:FormatMoney(val and val.rawPrice))

        if val and val.craftPrice then
            local cText = NS:FormatMoney(val.craftPrice)
            if val.craftDelta then
                local sign = val.craftDelta >= 0 and "|cff1eff00+|r" or "|cffff4444-|r"
                cText = cText .. " " .. sign
            end
            r.col4:SetText(cText)
        else
            r.col4:SetText(COL_MUTED .. "--|r")
        end

        self.y = self.y - 34
    end

    function b:Row(leftText, rightText, subText, opts)
        opts = opts or {}
        self.idx = self.idx + 1
        local r = AcquireRow(self.idx)
        r:SetPoint("TOPLEFT", scrollChild, "TOPLEFT", 0, self.y)
        r:SetWidth(self.width)

        r.itemID  = opts.itemID
        r.spellID = opts.spellID

        if opts.highlight then
            r:SetBackdropColor(0.30, 0.23, 0.11, 0.55)
        elseif self.idx % 2 == 0 then
            r:SetBackdropColor(1, 0.96, 0.88, 0.05)
        else
            r:SetBackdropColor(0, 0, 0, 0.26)
        end

        local showIcon = (opts.itemID ~= nil) or (opts.spellID ~= nil) or (opts.icon ~= nil)
        local leftPad = showIcon and 42 or 10

        if showIcon then
            r.iconBorder:ClearAllPoints()
            r.iconBorder:SetSize(28, 28)
            r.iconBorder:SetPoint("TOPLEFT", r, "TOPLEFT", 6, -6)
            r.icon:SetTexture(GetSafeIcon(opts.itemID, opts.spellID, opts.icon))
            r.iconBorder:Show()
        else
            r.iconBorder:Hide()
        end

        local hasRight = rightText and rightText ~= ""
        local rightReserve = hasRight and 205 or 12

        r.left:ClearAllPoints()
        r.left:SetPoint("TOPLEFT", r, "TOPLEFT", leftPad, -6)
        r.left:SetWidth(math.max(180, self.width - leftPad - rightReserve))
        r.left:SetFontObject("GameFontHighlight")
        r.left:SetWordWrap(true)
        r.left:SetText(leftText or "")

        r.right:SetText(rightText or "")

        if subText and subText ~= "" then
            r.sub:SetText(COL_PARCHMENT .. subText .. "|r")
        else
            r.sub:SetText("")
        end

        local textH = (r.left:GetStringHeight() or 15) + 12
        if subText and subText ~= "" then
            textH = textH + (r.sub:GetStringHeight() or 14) + 6
        end
        local minH = showIcon and 40 or 26
        local h = math.max(minH, math.ceil(textH))
        r:SetHeight(h)

        self.y = self.y - (h + 4)
    end

    function b:Finish()
        scrollChild:SetHeight(math.max(100, math.abs(self.y) + 12))
    end

    return b
end

---------------------------------------------------------------------------
-- Tab Renderers
---------------------------------------------------------------------------
local function RenderCurrentZone(b)
    local z  = NS:GetCurrentZoneInfo()
    local st = NS.SkillTracker:GetSnapshot()
    local tw = NS.TimeWindows:GetSnapshot()

    b:Header("Current Zone: " .. z.name .. "   " .. COL_MUTED .. "(" .. tw.blockLabel .. " • " .. tw.seasonLabel .. ")|r")

    if z.minSkill then
        local status = st.total >= z.noMissSkill and "|cff1eff00100% Catch Rate|r"
            or (st.total >= z.minSkill and ("|cffffff00Can Escape (need +" .. (z.noMissSkill - st.total) .. " for 100%)|r")
            or ("|cffff4444Cannot Cast (need +" .. (z.minSkill - st.total) .. " min)|r"))
        local capLine = string.format("Effective Skill: |cffffffff%d|r   |   Zone Bracket: |cffffd100%d / %d|r", st.total, z.minSkill, z.noMissSkill)
        b:Row(capLine, status, z.notes, { icon = ICON_FISHING, highlight = true })
    else
        b:Row("Effective Skill: |cffffffff" .. st.total .. "|r", COL_MUTED .. "No Bracket|r", z.notes, { icon = ICON_FISHING })
    end

    if z.hazards then
        b:Row("|cffff4444Hazard Warning:|r " .. z.hazards, "", "")
    end
    if z.pools and #z.pools > 0 then
        b:Row("|cffffd100Pools & Nodes:|r " .. COL_PARCHMENT .. table.concat(z.pools, ", ") .. "|r", "", "")
    end
    if z.trainers and #z.trainers > 0 then
        b:Row("|cff1eff00Trainers / NPCs:|r " .. COL_PARCHMENT .. table.concat(z.trainers, "  |  ") .. "|r", "", "")
    end

    local ranked = NS.Pricing:GetZoneFishRanked(z)
    if #ranked == 0 then
        b:Row("No fish entries mapped for this zone.", "", "Switch to 'All Fish & Prices' or 'Hidden Spots' to plan your next stop.")
        UpdateDetailPanel(nil)
        return
    end

    b:FishTableHeader()

    local selectedFish = nil
    for _, item in ipairs(ranked) do
        if item.fish.key == selectedFishKey then
            selectedFish = item.fish
            break
        end
    end
    if not selectedFish then
        selectedFish = ranked[1].fish
        selectedFishKey = selectedFish.key
    end

    for _, item in ipairs(ranked) do
        local fish = item.fish
        b:FishRow(fish, item.valuation, item.status, fish.key == selectedFishKey, function()
            selectedFishKey = fish.key
            Enc:Refresh(false)
        end)
    end

    UpdateDetailPanel(selectedFish, z.zoneKey)
end

local function MatchesSearch(fish, q)
    if not q or q == "" then return true end
    if fish.name and fish.name:lower():find(q, 1, true) then return true end
    if fish.craftLabel and fish.craftLabel:lower():find(q, 1, true) then return true end
    if fish.notes and fish.notes:lower():find(q, 1, true) then return true end
    if fish.zones then
        for _, zn in ipairs(fish.zones) do
            if zn:lower():find(q, 1, true) then return true end
        end
    end
    return false
end

local function RenderAllFish(b)
    local q = (searchQuery or ""):lower():match("^%s*(.-)%s*$")
    local list = {}

    for _, f in ipairs(NS.FishDB) do
        if (activeFishFilter == "all" or f.category == activeFishFilter) and MatchesSearch(f, q) then
            local val = NS.Pricing:GetFishValuation(f)
            local st  = NS.TimeWindows:GetFishStatus(f)
            table.insert(list, {
                fish = f,
                val = val,
                status = st,
                rawPrice = (val and val.rawPrice) or 0,
                craftPrice = (val and val.craftPrice) or 0,
            })
        end
    end

    table.sort(list, function(a, b2)
        local diff = 0
        if sortCol == "name" then
            if a.fish.name ~= b2.fish.name then
                diff = (a.fish.name < b2.fish.name) and -1 or 1
            end
        elseif sortCol == "skill" then
            diff = (a.fish.minSkill or 1) - (b2.fish.minSkill or 1)
        elseif sortCol == "raw" then
            diff = a.rawPrice - b2.rawPrice
        elseif sortCol == "craft" then
            diff = a.craftPrice - b2.craftPrice
        else -- "status"
            diff = a.status.priority - b2.status.priority
            if diff == 0 then
                diff = a.rawPrice - b2.rawPrice
            end
        end

        if diff == 0 then
            return a.fish.name < b2.fish.name
        end
        return sortAsc and (diff < 0) or (diff > 0)
    end)

    if #list == 0 then
        b:Row("No fish match your current filter or search.", "", "Try clearing the search box or switching the category filter to 'All'.")
        UpdateDetailPanel(nil)
        return
    end

    local selectedFish = nil
    for _, entry in ipairs(list) do
        if entry.fish.key == selectedFishKey then
            selectedFish = entry.fish
            break
        end
    end
    if not selectedFish then
        selectedFish = list[1].fish
        selectedFishKey = selectedFish.key
    end

    for _, entry in ipairs(list) do
        local fish = entry.fish
        b:FishRow(fish, entry.val, entry.status, fish.key == selectedFishKey, function()
            selectedFishKey = fish.key
            Enc:Refresh(false)
        end)
    end

    UpdateDetailPanel(selectedFish, nil)
end

local function RenderEnhancements(b)
    local st = NS.SkillTracker:GetSnapshot()
    local tw = NS.TimeWindows:GetSnapshot()
    local E  = NS.EnhancementsDB

    b:Header("Active Timers, Cooldowns & Events")
    b:Row("Stranglethorn Fishing Extravaganza (Sundays 14:00-16:00)", tw.extravaganzaText,
        "250 winners per ruleset in Forever — spend Extravaganza Coins at Jang (Booty Bay 26.7, 76.4).",
        { itemID = 19807, icon = ICON_CLOCK, highlight = true })

    local activeLureID = nil
    if st.lureName then
        for _, l in ipairs(E.Lures) do
            if l.name == st.lureName then activeLureID = l.itemID break end
        end
    end
    b:Row("Active Lure",
        st.lureName and ("|cff1eff00" .. st.lureName .. " (" .. NS:FormatDuration(st.lureRemaining) .. ")|r") or (COL_MUTED .. "None|r"),
        "",
        { itemID = activeLureID, icon = 134294 })

    if #st.activeAuras > 0 then
        for _, a in ipairs(st.activeAuras) do
            local remStr = a.remaining and ("|cff1eff00" .. NS:FormatDuration(a.remaining) .. "|r") or "|cff1eff00Active|r"
            local note = (a.name == "Uncommon Fishing")
                and "Lost on death • Community reports best results in inland waters (ocean/coastal often yields 0 bloated fish)."
                or ((a.bonus and a.bonus > 0) and ("+" .. a.bonus .. " Fishing Skill active.") or "Active camp/fishing aura.")
            b:Row(a.name, remStr, note, { spellID = a.spellId, icon = a.icon or ICON_FISHING })
        end
    else
        b:Row("Active Fishing Buffs", COL_MUTED .. "None|r",
            "Displays live timers for Uncommon Fishing, Rare Fishing, Fish Bowl, Shiny Silver Coin, and Fishing Food.",
            { icon = ICON_FISHING })
    end

    if #st.cooldowns > 0 then
        for _, cd in ipairs(st.cooldowns) do
            local status = (cd.remaining and cd.remaining > 0)
                and ("|cffffff00" .. NS:FormatDuration(cd.remaining) .. "|r")
                or "|cff1eff00Ready|r"
            b:Row(cd.name, status, "", { itemID = cd.itemID, icon = ICON_CLOCK })
        end
    else
        b:Row("Owned Item Cooldowns", COL_MUTED .. "None in bags|r",
            "Automatically tracks Fishing Rack/Hut (1h), Wide-Brimmed Hat (10m), Surfer Shoes (1h), Hook, and Dedicated Study (23h).",
            { icon = ICON_CLOCK })
    end

    local function OwnedTag(itemID)
        if not itemID then return COL_MUTED .. "(Auto-ID)|r" end
        local count, equipped = NS.SkillTracker:GetOwnedCount(itemID)
        if equipped then return "|cff1eff00Equipped|r" end
        if count > 0 then return "|cffffd100In Bags (" .. count .. ")|r" end
        return COL_MUTED .. "Not Owned|r"
    end

    b:Header("Fishing Poles")
    for _, p in ipairs(E.Poles) do
        local tag = p.isForeverNew and " |cffffb000[Forever]|r" or ""
        b:Row(string.format("%s |cff1eff00(+%d)|r%s", p.name, p.bonus, tag), OwnedTag(p.itemID),
            string.format("Req Skill %d / Lvl %d  •  %s", p.reqSkill or 1, p.reqLevel or 1, p.source),
            { itemID = p.itemID, icon = ICON_FISHING })
    end

    b:Header("Lures (Temporary Pole Enchants — Do Not Stack)")
    for _, l in ipairs(E.Lures) do
        local tag = l.isForeverNew and " |cffffb000[Forever]|r" or ""
        b:Row(string.format("%s |cff1eff00(+%d, %dm)|r%s", l.name, l.bonus, math.floor((l.duration or 600) / 60), tag),
            OwnedTag(l.itemID), string.format("Req Skill %d  •  %s", l.reqSkill or 1, l.source),
            { itemID = l.itemID, icon = 134294 })
    end

    b:Header("Permanent Gear & Enchants")
    for _, g in ipairs(E.GearAndEnchants) do
        local tag = g.unverified and " |cffffff00[Unverified]|r" or ""
        b:Row(string.format("%s |cff1eff00(+%d, %s)|r%s", g.name, g.bonus, g.slot, tag),
            g.itemID and OwnedTag(g.itemID) or (g.spellID and (COL_LABEL .. "Enchant|r") or ""),
            g.source,
            { itemID = g.itemID, spellID = g.spellID, icon = 136244 })
    end

    b:Header("Fishing Foods & Buff Consumables (Reworked in Forever)")
    for _, f in ipairs(E.FoodsAndConsumables) do
        local tag = f.isForeverNew and " |cffffb000[Forever]|r" or ""
        b:Row(string.format("%s |cff1eff00(+%d, %dm)|r%s", f.name, f.bonus, math.floor((f.duration or 900) / 60), tag),
            OwnedTag(f.itemID), f.source,
            { itemID = f.itemID, icon = ICON_FISHING })
    end

    b:Header("Fishing Camp Objects (Shared 1-Hour Cooldown, Requires Campfire)")
    for _, c in ipairs(E.CampObjects) do
        b:Row(string.format("%s |cffffd100(Skill %d)|r |cffffb000[Forever]|r", c.name, c.reqSkill), OwnedTag(c.itemID),
            c.effect .. "\nMats: " .. c.reagents .. "  •  " .. c.source,
            { itemID = c.itemID, icon = 135805 })
    end

    b:Header("Forever Legacy System Perks")
    for _, lp in ipairs(E.LegacyPerks) do
        local tag = lp.unverified and " |cffffff00[Bug Report]|r" or ""
        b:Row(lp.name .. tag, lp.cooldown and "|cffffd10023h CD|r" or "|cff1eff00Passive|r",
            lp.effect .. "  •  " .. (lp.notes or ""),
            { icon = ICON_BOOK })
    end

    b:Header("Special Utility & Extravaganza Items")
    for _, s in ipairs(E.SpecialItems) do
        local tag = s.isForeverNew and " |cffffb000[Forever]|r" or ""
        b:Row(s.name .. tag, OwnedTag(s.itemID), s.source,
            { itemID = s.itemID, icon = ICON_FISHING })
    end

    b:Header("Artisan Fishing Quest (225-300) — " .. E.ArtisanQuest.npc)
    for _, qf in ipairs(E.ArtisanQuest.fish) do
        b:Row(qf.name, COL_LABEL .. "Open Water|r", qf.location, { icon = ICON_FISHING })
    end
end

local function RenderHiddenSpots(b)
    b:Header("Hidden, New WoW: Forever & Niche Fishing Locations")
    for _, spot in ipairs(NS.HiddenSpots) do
        b:Row(
            string.format("%s  |cffffb000[%s]|r", spot.name, spot.tag),
            "|cffffd100" .. spot.zone .. "|r (" .. spot.skillReq .. ")",
            "Where: " .. spot.coords .. "\n" .. spot.details,
            { icon = ICON_MAP }
        )
    end
end

local function RenderSessionStats(b)
    local ss = NS.CatchLogger:GetSessionSummary()
    local sp = (NS.CatchLogger and NS.CatchLogger.GetSkillProgress) and NS.CatchLogger:GetSkillProgress() or nil
    local sessEsc = ss.escapes or 0
    local sessEscRate = ss.escapeRate or 0
    local escColor = sessEsc > 0 and "|cffff6666" or "|cff1eff00"
    local openTag = (ss.openedCount and ss.openedCount > 0)
        and string.format("  •  Opened: |cffffd100%d|r", ss.openedCount)
        or ""
    local skillTag = (ss.skillUps and ss.skillUps > 0)
        and string.format("  •  Skill: |cff1eff00+%d|r", ss.skillUps)
        or ""
    local modeStr = (NS.Pricing and NS.Pricing:IsVendorMode()) and "Vendor Prices" or "Auctionator (AH) Prices"

    b:Header("Current Fishing Session  " .. COL_MUTED .. "(" .. modeStr .. ")|r")
    b:Row(
        string.format("Casts: |cffffffff%d|r  •  Items: |cffffffff%d|r  •  Escaped: %s%d (%.1f%%)|r%s%s  •  Time: |cffffffff%s|r",
            ss.casts, ss.totalItems, escColor, sessEsc, sessEscRate, skillTag, openTag,
            (ss.elapsed and ss.elapsed > 0) and NS:FormatDuration(ss.elapsed) or "0s"),
        NS:FormatMoney(ss.totalValue) .. "  (" .. NS:FormatMoney(ss.goldPerHour) .. "/hr)",
        "Opening caught clams/boxes mid-session automatically replaces their unopened value with the actual loot & coin inside.",
        { icon = ICON_FISHING, highlight = true }
    )

    if sp and sp.base > 0 and (not sp.isMaxed or #sp.history > 0) then
        b:Header("Fishing Skill-Up Tracker (Per Character)")
        local leftStr, rightStr
        local subParts = {}

        if sp.isMaxed then
            leftStr = string.format("Fishing Skill: |cff1eff00%d / %d (Maxed!)|r", sp.base, sp.max)
            rightStr = sp.avgCatchesPerUp
                and string.format("Avg: |cff89CFF0%.1f|r catches/pt (%d logged)", sp.avgCatchesPerUp, sp.totalUps)
                or "|cff1eff00Complete|r"
        elseif sp.isAtRankCap then
            leftStr = string.format("Fishing Skill: |cffffff00%d / %d (At Rank Cap)|r", sp.base, sp.max)
            rightStr = "|cffffff00Train Next Rank|r"
            if sp.capAdvice then table.insert(subParts, sp.capAdvice) end
        else
            leftStr = string.format("Skill: |cffffffff%d / %d|r  •  Since Last +1: |cff89CFF0%d / ~%d|r catches  •  Session: |cff1eff00+%d|r",
                sp.base, sp.max, sp.catchesSinceLastUp, sp.estNextCatches, sp.sessionUps)
            local avgPart = sp.avgCatchesPerUp
                and string.format("Avg %.1f/pt  •  ", sp.avgCatchesPerUp)
                or ""
            rightStr = string.format("%s~%d catches to 300", avgPart, sp.estToMax)
            if sp.max < 300 then
                table.insert(subParts, string.format("Est. ~%d catches to %d rank cap", sp.estToRankCap, sp.max))
            end
        end

        if #sp.history > 0 then
            local recParts = {}
            for i = 1, math.min(6, #sp.history) do
                local h = sp.history[i]
                local cTxt = (h.catches and h.catches > 0) and (h.catches .. "c") or (h.source or "?")
                table.insert(recParts, string.format("%d (%s)", h.skill, cTxt))
            end
            table.insert(subParts, "Recent skill-ups: " .. table.concat(recParts, ", "))
        else
            table.insert(subParts, "Skill-up catch counts record automatically as you level Fishing (HUD line auto-hides at 300).")
        end

        b:Row(leftStr, rightStr, table.concat(subParts, "  •  "), { icon = ICON_BOOK, highlight = not sp.isMaxed })
    end

    local lootList = {}
    for _, entry in pairs(ss.items) do
        table.insert(lootList, entry)
    end
    table.sort(lootList, function(a, b2) return a.value > b2.value end)

    local hasCoin = ss.coinCopper and ss.coinCopper > 0
    if #lootList > 0 or hasCoin or sessEsc > 0 then
        for _, entry in ipairs(lootList) do
            local pct = ss.casts > 0 and (entry.count / ss.casts * 100) or 0
            b:Row(
                string.format("%s  |cffffd100x%d|r", entry.name, entry.count),
                NS:FormatMoney(entry.value),
                string.format("Session rate: %.1f%% per cast", pct),
                { itemID = entry.itemID, icon = ICON_FISHING }
            )
        end
        if hasCoin then
            b:Row(
                "|cffffd700Coin (Opened Boxes)|r",
                NS:FormatMoney(ss.coinCopper),
                string.format("Raw currency looted from %d container(s) opened this session.", ss.openedCount or 1),
                { icon = ICON_COIN }
            )
        end
        if sessEsc > 0 then
            b:Row(
                string.format("|cffff6666Fish Got Away|r  |cffffd100x%d|r", sessEsc),
                string.format("|cffff6666%.1f%%|r", sessEscRate),
                "Skill-check escapes this session (\"Your fish got away!\").",
                { icon = ICON_FISHING }
            )
        end
    else
        b:Row(COL_MUTED .. "No catches logged in this session yet.|r", "",
            "Cast your line — Lucky Catch automatically logs every fish, skill-up, escape, box drop, and Gold/Hr.", { icon = ICON_FISHING })
    end

    -- All-Time Opened Containers Section
    b:Header("Opened Clams, Trunks & Boxes (All-Time Drop Rates)")
    local cStats = (NS.CatchLogger and NS.CatchLogger.GetContainerStats) and NS.CatchLogger:GetContainerStats() or {}
    if #cStats == 0 then
        b:Row(COL_MUTED .. "No fishing clams, trunks, bloated fish, or boxes opened yet.|r", "",
            "Open any caught clam, bloated fish, trunk, or Forever chest in your bags to start tracking drop rates & avg gold per box.",
            { icon = ICON_CHEST })
    else
        for _, c in ipairs(cStats) do
            local dropParts = {}
            for _, d in ipairs(c.drops) do
                table.insert(dropParts, string.format("%s: %.1f%% (%d)", d.name, d.rate, d.count))
            end
            if c.avgCopper and c.avgCopper > 0 then
                table.insert(dropParts, "Avg Coin: " .. NS:FormatMoney(c.avgCopper))
            end
            local rightText = string.format("|cffffd100%d opened|r  •  Avg: %s", c.opened, NS:FormatMoney(c.avgValue))
            local subText = #dropParts > 0 and table.concat(dropParts, "  •  ") or "No items recorded."
            b:Row("|cffffffff" .. c.name .. "|r", rightText, subText, { itemID = c.itemID, icon = ICON_CHEST })
        end
    end

    -- All-Time Zone Catch Rates
    b:Header("All-Time Logged Zone Catch Rates (SavedVariables)")
    local totalAll = (LuckyCatchDB and LuckyCatchDB.catches and LuckyCatchDB.catches.totalCasts) or 0
    if totalAll == 0 then
        b:Row(COL_MUTED .. "No persistent casts recorded yet.|r", "",
            "As you fish across WoW: Forever, your verified catch percentages and escape rates per zone appear here.", { icon = ICON_MAP })
        return
    end

    local allEscapes, allEscRate = 0, 0
    if NS.CatchLogger and NS.CatchLogger.GetAllTimeEscapes then
        allEscapes, allEscRate = NS.CatchLogger:GetAllTimeEscapes()
    end
    local allEscColor = allEscapes > 0 and "|cffff6666" or "|cff1eff00"

    b:Row(
        string.format("All-Time Total Casts: |cffffffff%d|r   •   Total Escaped: %s%d (%.1f%%)|r",
            totalAll, allEscColor, allEscapes, allEscRate),
        "",
        "Per-zone catch percentages below reflect raw casts (including escaped casts and unopened containers caught).",
        { icon = ICON_MAP, highlight = true }
    )

    for zoneKey, zData in pairs(LuckyCatchDB.catches.zones) do
        if zData.casts and zData.casts > 0 then
            local parts = {}
            for itemID, qty in pairs(zData.items or {}) do
                local name = (NS.FishByID[itemID] and NS.FishByID[itemID].name)
                    or C_Item.GetItemInfo(itemID)
                    or ("Item " .. itemID)
                table.insert(parts, string.format("%s: %.1f%% (%d)", name, (qty / zData.casts) * 100, qty))
            end
            table.sort(parts)

            local zEsc = zData.escapes or 0
            local rightText = zData.casts .. " casts"
            if zEsc > 0 then
                rightText = string.format("%d casts  |cffff6666(%d esc, %.1f%%)|r",
                    zData.casts, zEsc, (zEsc / zData.casts) * 100)
            end

            local subLine = #parts > 0 and table.concat(parts, "  •  ") or "Only escaped casts recorded in this zone so far."
            b:Row("|cffffd100" .. zoneKey .. "|r", rightText, subLine, { icon = ICON_MAP })
        end
    end
end

---------------------------------------------------------------------------
-- Dynamic Layout (Responsive Tabs, Filters, Sort Headers & Inspector)
---------------------------------------------------------------------------
local function UpdateSortHeaderLabels()
    local rawLabel = (NS.Pricing and NS.Pricing:IsVendorMode()) and "Raw Vendor" or "Raw AH"
    local labels = {
        name   = "Fish",
        status = "Window",
        skill  = "Min",
        raw    = rawLabel,
        craft  = "Craft / Profit",
    }
    for key, btn in pairs(colHeaderBtns) do
        local arrow = ""
        if sortCol == key then
            arrow = sortAsc and " ^" or " v"
        end
        btn.text:SetText("|cffffd100" .. labels[key] .. arrow .. "|r")
    end
end

local function LayoutTopControls()
    if not mainFrame then return end
    local usableW = math.max(540, mainFrame:GetWidth() - 28)

    local tabGap = 4
    local tabW = math.floor((usableW - (tabGap * (#TABS - 1))) / #TABS)
    for i, btn in ipairs(tabButtons) do
        btn:ClearAllPoints()
        btn:SetSize(tabW, 24)
        btn:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14 + ((i - 1) * (tabW + tabGap)), -30)
    end

    local fGap = 4
    local fW = math.floor((usableW - (fGap * (#FISH_FILTERS - 1))) / #FISH_FILTERS)
    for i, fb in ipairs(filterButtons) do
        fb:ClearAllPoints()
        fb:SetSize(fW, 20)
        fb:SetPoint("TOPLEFT", filterBar, "TOPLEFT", (i - 1) * (fW + fGap), 0)
    end
end

function Enc:Refresh(resetScroll)
    if not mainFrame or not mainFrame:IsShown() then return end

    local savedScroll = scrollFrame:GetVerticalScroll() or 0

    LayoutTopControls()
    ClearRows()

    local isAllFish = (activeTab == 2)
    local hasDetail = (activeTab == 1 or activeTab == 2)

    filterBar:SetShown(isAllFish)
    colHeaderBar:SetShown(isAllFish)
    detailPanel:SetShown(hasDetail)

    if endSessionBtn then
        local showEnd = (activeTab == 5)
        endSessionBtn:SetShown(showEnd)
        if showEnd and NS.CatchLogger then
            local ss = NS.CatchLogger:GetSessionSummary()
            if ss.casts > 0 then
                endSessionBtn:Enable()
            else
                endSessionBtn:Disable()
            end
        end
    end

    local topY = isAllFish and -134 or -62
    local bottomY = hasDetail and 140 or 38

    scrollFrame:ClearAllPoints()
    scrollFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14, topY)
    scrollFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -34, bottomY)

    for _, btn in ipairs(tabButtons) do
        if btn.tabID == activeTab then
            btn:Disable()
        else
            btn:Enable()
        end
    end
    for _, fb in ipairs(filterButtons) do
        if fb.filterKey == activeFishFilter then
            fb:Disable()
        else
            fb:Enable()
        end
    end

    UpdateSortHeaderLabels()

    local b = NewBuilder()
    if activeTab == 1 then
        RenderCurrentZone(b)
    elseif activeTab == 2 then
        RenderAllFish(b)
    elseif activeTab == 3 then
        RenderEnhancements(b)
    elseif activeTab == 4 then
        RenderHiddenSpots(b)
    elseif activeTab == 5 then
        RenderSessionStats(b)
    end
    b:Finish()

    if scrollFrame.UpdateScrollChildRect then
        scrollFrame:UpdateScrollChildRect()
    end

    if resetScroll then
        scrollFrame:SetVerticalScroll(0)
    else
        local maxScroll = scrollFrame:GetVerticalScrollRange() or 0
        scrollFrame:SetVerticalScroll(math.max(0, math.min(savedScroll, maxScroll)))
    end

    UpdateScaleLabels()
end

function Enc:ResetLayout()
    if LuckyCatchDB and LuckyCatchDB.ui then
        LuckyCatchDB.ui.guideWidth  = DEFAULT_W
        LuckyCatchDB.ui.guideHeight = DEFAULT_H
        LuckyCatchDB.ui.guideScale  = 1.0
        LuckyCatchDB.ui.guidePoint  = { "CENTER", "UIParent", "CENTER", 0, 0 }
    end
    RestoreLayout()
    self:Refresh(true)
end

function Enc:Init()
    if mainFrame then return end
    EnsureUIDefaults()

    -- Native Blizzard Stone & Gold Window
    mainFrame = CreateFrame("Frame", "LuckyCatchEncyclopedia", UIParent, "BasicFrameTemplateWithInset")
    mainFrame:SetClampedToScreen(true)
    mainFrame:SetMovable(true)
    mainFrame:SetResizable(true)
    mainFrame:EnableMouse(true)
    mainFrame:RegisterForDrag("LeftButton")
    mainFrame:SetScript("OnDragStart", mainFrame.StartMoving)
    mainFrame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveLayout()
    end)

    if mainFrame.SetResizeBounds then
        mainFrame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    elseif mainFrame.SetMinResize then
        mainFrame:SetMinResize(MIN_W, MIN_H)
        mainFrame:SetMaxResize(MAX_W, MAX_H)
    end

    mainFrame:SetScript("OnSizeChanged", function()
        LayoutTopControls()
    end)
    mainFrame:Hide()

    tinsert(UISpecialFrames, "LuckyCatchEncyclopedia")

    local titleFS = mainFrame.TitleText or (mainFrame.TitleContainer and mainFrame.TitleContainer.TitleText)
    if titleFS then
        titleFS:SetText("Lucky Catch — WoW: Forever Fishing Guide")
    end

    if mainFrame.Inset then
        mainFrame.Inset:ClearAllPoints()
        mainFrame.Inset:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 10, -56)
        mainFrame.Inset:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -10, 32)
    end

    -- Top Tabs
    for _, tab in ipairs(TABS) do
        local btn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
        btn:SetText(tab.label)
        btn.tabID = tab.id
        btn:SetScript("OnClick", function()
            activeTab = tab.id
            Enc:Refresh(true)
        end)
        table.insert(tabButtons, btn)
    end

    -- Category Filter + Search Bar (Tab 2 only)
    filterBar = CreateFrame("Frame", nil, mainFrame)
    filterBar:SetHeight(48)
    filterBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14, -60)
    filterBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -14, -60)
    filterBar:Hide()

    for _, f in ipairs(FISH_FILTERS) do
        local fb = CreateFrame("Button", nil, filterBar, "UIPanelButtonTemplate")
        fb:SetText(f.label)
        fb.filterKey = f.key
        fb:SetScript("OnClick", function()
            activeFishFilter = f.key
            Enc:Refresh(true)
        end)
        table.insert(filterButtons, fb)
    end

    -- Search Input on Row 2 of filterBar
    local searchLbl = filterBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    searchLbl:SetPoint("TOPLEFT", filterBar, "TOPLEFT", 2, -29)
    searchLbl:SetText("Search:")

    searchBox = CreateFrame("EditBox", "LuckyCatchSearchBox", filterBar, "InputBoxTemplate")
    searchBox:SetSize(220, 20)
    searchBox:SetPoint("LEFT", searchLbl, "RIGHT", 10, 0)
    searchBox:SetAutoFocus(false)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnTextChanged", function(self)
        searchQuery = self:GetText() or ""
        if mainFrame and mainFrame:IsShown() and activeTab == 2 then
            Enc:Refresh(true)
        end
    end)

    local clearSearchBtn = CreateFrame("Button", nil, filterBar, "UIPanelButtonTemplate")
    clearSearchBtn:SetSize(48, 20)
    clearSearchBtn:SetPoint("LEFT", searchBox, "RIGHT", 4, 0)
    clearSearchBtn:SetText("Clear")
    clearSearchBtn:SetScript("OnClick", function()
        searchBox:SetText("")
        searchBox:ClearFocus()
    end)

    local sortHint = filterBar:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    sortHint:SetPoint("RIGHT", filterBar, "RIGHT", -2, -13)
    sortHint:SetText(COL_MUTED .. "Tip: Click headers to sort • Click any row for full details|r")

    -- Clickable Column Header Bar (Tab 2 only, aligned with scrollFrame width)
    colHeaderBar = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
    colHeaderBar:SetHeight(22)
    colHeaderBar:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14, -110)
    colHeaderBar:SetPoint("TOPRIGHT", mainFrame, "TOPRIGHT", -34, -110)
    colHeaderBar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    colHeaderBar:SetBackdropColor(0.18, 0.14, 0.08, 0.95)
    colHeaderBar:Hide()

    local function MakeColHeader(key, width, justify)
        local btn = CreateFrame("Button", nil, colHeaderBar)
        btn:SetHeight(22)
        if width then btn:SetWidth(width) end
        btn.hl = btn:CreateTexture(nil, "HIGHLIGHT")
        btn.hl:SetAllPoints()
        btn.hl:SetColorTexture(1, 0.82, 0, 0.15)
        btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        btn.text:SetAllPoints()
        btn.text:SetJustifyH(justify or "LEFT")
        btn:SetScript("OnClick", function()
            if sortCol == key then
                sortAsc = not sortAsc
            else
                sortCol = key
                sortAsc = (key == "name" or key == "skill")
            end
            Enc:Refresh(true)
        end)
        colHeaderBtns[key] = btn
        return btn
    end

    local hCraft  = MakeColHeader("craft",  112, "RIGHT")
    local hRaw    = MakeColHeader("raw",     84, "RIGHT")
    local hSkill  = MakeColHeader("skill",   42, "CENTER")
    local hStatus = MakeColHeader("status",  78, "CENTER")
    local hName   = MakeColHeader("name",   nil, "LEFT")

    hCraft:SetPoint("RIGHT", colHeaderBar, "RIGHT", -8, 0)
    hRaw:SetPoint("RIGHT", hCraft, "LEFT", -8, 0)
    hSkill:SetPoint("RIGHT", hRaw, "LEFT", -6, 0)
    hStatus:SetPoint("RIGHT", hSkill, "LEFT", -6, 0)
    hName:SetPoint("LEFT", colHeaderBar, "LEFT", 38, 0)
    hName:SetPoint("RIGHT", hStatus, "LEFT", -8, 0)

    -- Scroll Frame with snappy mouse-wheel scrolling
    scrollFrame = CreateFrame("ScrollFrame", "LuckyCatchScrollFrame", mainFrame, "UIPanelScrollFrameTemplate")
    scrollFrame:SetPoint("TOPLEFT", mainFrame, "TOPLEFT", 14, -62)
    scrollFrame:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -34, 140)
    scrollFrame:EnableMouseWheel(true)
    scrollFrame:SetScript("OnMouseWheel", function(_, delta)
        HandleScrollWheel(delta)
    end)

    scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(700, 400)
    scrollFrame:SetScrollChild(scrollChild)

    -- Bottom Fish Inspector Panel (Shown on Tabs 1 & 2)
    detailPanel = CreateFrame("Frame", nil, mainFrame, "BackdropTemplate")
    detailPanel:SetHeight(100)
    detailPanel:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 14, 36)
    detailPanel:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -14, 36)
    detailPanel:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 12,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    detailPanel:SetBackdropColor(0.10, 0.08, 0.06, 0.96)
    detailPanel:SetBackdropBorderColor(0.76, 0.64, 0.36, 0.95)

    local iconBtn = CreateFrame("Button", nil, detailPanel, "BackdropTemplate")
    iconBtn:SetSize(44, 44)
    iconBtn:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 10, -10)
    iconBtn:SetBackdrop({
        bgFile   = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 10,
        insets   = { left = 2, right = 2, top = 2, bottom = 2 },
    })
    iconBtn:SetBackdropColor(0, 0, 0, 0.9)
    iconBtn:SetBackdropBorderColor(0.76, 0.64, 0.36, 1)
    iconBtn:SetScript("OnEnter", function(self)
        if detailPanel.itemID then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(detailPanel.itemID)
            GameTooltip:Show()
        end
    end)
    iconBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    detailPanel.icon = iconBtn:CreateTexture(nil, "ARTWORK")
    detailPanel.icon:SetPoint("TOPLEFT", iconBtn, "TOPLEFT", 3, -3)
    detailPanel.icon:SetPoint("BOTTOMRIGHT", iconBtn, "BOTTOMRIGHT", -3, 3)
    detailPanel.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    detailPanel.title = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    detailPanel.title:SetPoint("TOPLEFT", iconBtn, "TOPRIGHT", 10, -1)
    detailPanel.title:SetPoint("RIGHT", detailPanel, "RIGHT", -10, 0)
    detailPanel.title:SetJustifyH("LEFT")
    detailPanel.title:SetWordWrap(false)

    detailPanel.prices = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detailPanel.prices:SetPoint("TOPLEFT", detailPanel.title, "BOTTOMLEFT", 0, -4)
    detailPanel.prices:SetPoint("RIGHT", detailPanel, "RIGHT", -10, 0)
    detailPanel.prices:SetJustifyH("LEFT")
    detailPanel.prices:SetWordWrap(false)

    detailPanel.windows = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detailPanel.windows:SetPoint("TOPLEFT", detailPanel.prices, "BOTTOMLEFT", 0, -4)
    detailPanel.windows:SetPoint("RIGHT", detailPanel, "RIGHT", -10, 0)
    detailPanel.windows:SetJustifyH("LEFT")
    detailPanel.windows:SetWordWrap(false)

    detailPanel.zones = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detailPanel.zones:SetPoint("TOPLEFT", detailPanel, "TOPLEFT", 10, -59)
    detailPanel.zones:SetPoint("RIGHT", detailPanel, "RIGHT", -10, 0)
    detailPanel.zones:SetJustifyH("LEFT")
    detailPanel.zones:SetWordWrap(false)

    detailPanel.notes = detailPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    detailPanel.notes:SetPoint("TOPLEFT", detailPanel.zones, "BOTTOMLEFT", 0, -3)
    detailPanel.notes:SetPoint("RIGHT", detailPanel, "RIGHT", -10, 0)
    detailPanel.notes:SetJustifyH("LEFT")
    detailPanel.notes:SetWordWrap(true)

    -- Bottom Footer Bar: Toggle HUD, Price Source, Guide Scale, HUD Scale, Reset, End Session
    local hudBtn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    hudBtn:SetSize(78, 20)
    hudBtn:SetPoint("BOTTOMLEFT", mainFrame, "BOTTOMLEFT", 12, 8)
    hudBtn:SetText("Toggle HUD")
    hudBtn:SetScript("OnClick", function()
        if NS.HUD then NS.HUD:Toggle() end
    end)

    priceModeBtn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    priceModeBtn:SetSize(74, 20)
    priceModeBtn:SetPoint("LEFT", hudBtn, "RIGHT", 8, 0)
    priceModeBtn:SetScript("OnClick", function()
        if NS.Pricing and NS.Pricing.ToggleMode then
            NS.Pricing:ToggleMode()
        end
    end)
    priceModeBtn:SetScript("OnEnter", function(self)
        local isVend = NS.Pricing and NS.Pricing:IsVendorMode()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Price Source: " .. (isVend and "Vendor Sell" or "Auctionator (AH)"), 1, 0.82, 0)
        GameTooltip:AddLine("Click to switch between Auctionator (AH) prices and Vendor sell prices.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    priceModeBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local function MakeScaleControl(anchorTo, offsetX, getScale, setScale, labelOutSetter)
        local minus = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
        minus:SetSize(20, 20)
        minus:SetPoint("LEFT", anchorTo, "RIGHT", offsetX, 0)
        minus:SetText("-")

        local lbl = mainFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        lbl:SetPoint("LEFT", minus, "RIGHT", 4, 0)
        lbl:SetWidth(64)
        lbl:SetJustifyH("CENTER")
        labelOutSetter(lbl)

        local plus = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
        plus:SetSize(20, 20)
        plus:SetPoint("LEFT", lbl, "RIGHT", 4, 0)
        plus:SetText("+")

        minus:SetScript("OnClick", function()
            setScale(getScale() - 0.05)
            UpdateScaleLabels()
        end)
        plus:SetScript("OnClick", function()
            setScale(getScale() + 0.05)
            UpdateScaleLabels()
        end)
        return plus
    end

    local guidePlus = MakeScaleControl(priceModeBtn, 10,
        function() return (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.guideScale) or 1.0 end,
        function(val)
            val = math.max(0.70, math.min(1.35, val))
            if LuckyCatchDB and LuckyCatchDB.ui then LuckyCatchDB.ui.guideScale = val end
            mainFrame:SetScale(val)
        end,
        function(lbl) guideScaleLabel = lbl end
    )

    local hudPlus = MakeScaleControl(guidePlus, 10,
        function() return NS.HUD and NS.HUD:GetScale() or 1.0 end,
        function(val) if NS.HUD then NS.HUD:SetScale(val) end end,
        function(lbl) hudScaleLabel = lbl end
    )

    local resetBtn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    resetBtn:SetSize(52, 20)
    resetBtn:SetPoint("LEFT", hudPlus, "RIGHT", 10, 0)
    resetBtn:SetText("Reset")
    resetBtn:SetScript("OnClick", function()
        Enc:ResetLayout()
        if NS.HUD then NS.HUD:ResetLayout() end
        NS:Print("Window sizes, scales, and positions reset.")
    end)
    resetBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Reset Layout", 1, 0.82, 0)
        GameTooltip:AddLine("Resets both the Guide and HUD sizes, scales, and positions to defaults.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    resetBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- End Session button (shown only on Tab 5: Session & Rates)
    endSessionBtn = CreateFrame("Button", nil, mainFrame, "UIPanelButtonTemplate")
    endSessionBtn:SetSize(84, 20)
    endSessionBtn:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -24, 8)
    endSessionBtn:SetText("End Session")
    endSessionBtn:SetScript("OnClick", EndCurrentSession)
    endSessionBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("End Current Session", 1, 0.82, 0)
        GameTooltip:AddLine("Prints a session recap to chat and clears current session stats. All-time zone catch rates are preserved.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    endSessionBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    endSessionBtn:Hide()

    -- Bottom-right Resize Grip
    local resizeBtn = CreateFrame("Button", nil, mainFrame)
    resizeBtn:SetSize(16, 16)
    resizeBtn:SetPoint("BOTTOMRIGHT", mainFrame, "BOTTOMRIGHT", -4, 4)
    resizeBtn:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeBtn:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeBtn:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resizeBtn:SetScript("OnMouseDown", function()
        mainFrame:StartSizing("BOTTOMRIGHT")
    end)
    resizeBtn:SetScript("OnMouseUp", function()
        mainFrame:StopMovingOrSizing()
        SaveLayout()
        Enc:Refresh(false)
    end)

    RestoreLayout()
    LayoutTopControls()
    UpdateScaleLabels()
end

function Enc:Toggle()
    if not mainFrame then self:Init() end
    if mainFrame:IsShown() then
        mainFrame:Hide()
    else
        mainFrame:Show()
        self:Refresh(false)
    end
end

NS:RegisterCallback("READY", function() Enc:Init() end)
NS:RegisterCallback("ZONE_UPDATED", function() if activeTab == 1 then Enc:Refresh(false) end end)
NS:RegisterCallback("SKILL_UPDATED", function() if activeTab == 1 or activeTab == 3 or activeTab == 5 then Enc:Refresh(false) end end)
NS:RegisterCallback("SESSION_UPDATED", function() if activeTab == 5 then Enc:Refresh(false) end end)
NS:RegisterCallback("PRICE_MODE_UPDATED", function() Enc:Refresh(false) end)