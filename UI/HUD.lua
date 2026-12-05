local _, NS = ...

local HUD = {}
NS.HUD = HUD

local DEFAULT_W, DEFAULT_H = 300, 262
local MIN_W, MIN_H = 265, 200
local MAX_W, MAX_H = 520, 480
local FALLBACK_FISH_ICON = 136245 -- Trade_Fishing
local ICON_COIN          = 133784 -- INV_Misc_Coin_01
local TOTAL_PAGES = 3 -- 1 = Top Zone Catches, 2 = Current Session, 3 = All-Time Catches
local FISHING_POLE_SUBCLASS = (Enum and Enum.ItemWeaponSubclass and Enum.ItemWeaponSubclass.Fishingpole) or 20

-- Known Fishing spell IDs across Classic, Forever, and Mainline
local FISHING_SPELL_IDS = {
    [7620]   = true, -- Apprentice
    [7731]   = true, -- Journeyman
    [7732]   = true, -- Expert
    [18248]  = true, -- Artisan
    [33095]  = true, -- Master
    [51294]  = true, -- Grand Master
    [88868]  = true, -- Illustrious
    [110410] = true, -- Zen
    [131474] = true, -- Fishing (generic)
    [131476] = true, -- Fishing Cast
    [131490] = true, -- Fishing
}

local frame
local lines = {}
local lureIcon
local buffRowPool = {}
local fishRowPool = {}
local currentPage = 1
local hadFishingPole = false
local unequipCheckPending = false

local function GetSafeIcon(itemID, fallback)
    if itemID then
        if C_Item and C_Item.GetItemIconByID then
            local icon = C_Item.GetItemIconByID(itemID)
            if icon then return icon end
        end
        if C_Item and C_Item.GetItemInfo then
            local icon = select(10, C_Item.GetItemInfo(itemID))
            if icon then return icon end
        end
    end
    return fallback or FALLBACK_FISH_ICON
end

local function IsFishingPoleEquipped()
    local itemID = GetInventoryItemID("player", 16) -- MainHandSlot
    if not itemID then return false end
    if NS.PolesByID and NS.PolesByID[itemID] then return true end

    if C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, _, _, classID, subClassID = C_Item.GetItemInfoInstant(itemID)
        if classID == 2 and subClassID == FISHING_POLE_SUBCLASS then
            return true
        end
    end

    if C_Item and C_Item.GetItemInfo then
        local _, _, _, _, _, _, itemSubType = C_Item.GetItemInfo(itemID)
        if type(itemSubType) == "string" and itemSubType:lower():find("fishing pole", 1, true) then
            return true
        end
    end

    return false
end

local function IsFishingCast(spellID, fallbackName)
    if spellID and FISHING_SPELL_IDS[spellID] then
        return true
    end

    local name = fallbackName
    if not name and spellID and C_Spell and C_Spell.GetSpellName then
        name = C_Spell.GetSpellName(spellID)
    end
    if not name and UnitChannelInfo then
        name = UnitChannelInfo("player")
    end

    if type(name) == "string" then
        local lower = name:lower()
        if lower == "fishing" or lower:find("^fishing") then
            return true
        end
    end

    return false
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

local function EnsureUIDefaults()
    if not LuckyCatchDB then return end
    LuckyCatchDB.ui = LuckyCatchDB.ui or {}
    local ui = LuckyCatchDB.ui
    if not ui.hudWidth  then ui.hudWidth  = DEFAULT_W end
    if not ui.hudHeight then ui.hudHeight = DEFAULT_H end
    if not ui.hudScale  then ui.hudScale  = 1.0 end
    if not ui.hudPage or ui.hudPage < 1 or ui.hudPage > TOTAL_PAGES then
        ui.hudPage = 1
    end
    currentPage = ui.hudPage
end

local function SaveLayout()
    if not LuckyCatchDB or not LuckyCatchDB.ui or not frame then return end
    local ui = LuckyCatchDB.ui
    local point, _, relPoint, x, y = frame:GetPoint()
    ui.hudPoint  = { point, "UIParent", relPoint, math.floor(x + 0.5), math.floor(y + 0.5) }
    ui.hudWidth  = math.floor(frame:GetWidth() + 0.5)
    ui.hudHeight = math.floor(frame:GetHeight() + 0.5)
end

local function RestoreLayout()
    if not frame then return end
    EnsureUIDefaults()
    local ui = LuckyCatchDB and LuckyCatchDB.ui

    frame:SetSize(math.max(MIN_W, (ui and ui.hudWidth) or DEFAULT_W), (ui and ui.hudHeight) or DEFAULT_H)
    frame:SetScale((ui and ui.hudScale) or 1.0)
    frame:ClearAllPoints()
    local p = ui and ui.hudPoint
    if p and p[1] then
        frame:SetPoint(p[1], UIParent, p[3] or "CENTER", p[4] or 0, p[5] or 180)
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 0, 180)
    end
end

local function SetPage(page)
    if page < 1 then
        page = TOTAL_PAGES
    elseif page > TOTAL_PAGES then
        page = 1
    end
    currentPage = page
    if LuckyCatchDB and LuckyCatchDB.ui then
        LuckyCatchDB.ui.hudPage = page
    end
    HUD:Refresh()
end

local function AcquireBuffRow(index)
    local row = buffRowPool[index]
    if not row then
        row = CreateFrame("Button", nil, frame)
        row:SetHeight(17)
        row:EnableMouse(true)

        row.hl = row:CreateTexture(nil, "HIGHLIGHT")
        row.hl:SetAllPoints()
        row.hl:SetColorTexture(1, 0.82, 0, 0.08)

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(15, 15)
        row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.right:SetJustifyH("RIGHT")

        row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.left:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetJustifyH("LEFT")
        row.left:SetWordWrap(false)

        row:SetScript("OnEnter", function(self)
            if self.spellId then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetSpellByID(self.spellId)
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        buffRowPool[index] = row
    end
    return row
end

local function AcquireFishRow(index)
    local row = fishRowPool[index]
    if not row then
        row = CreateFrame("Button", nil, frame)
        row:SetHeight(17)
        row:EnableMouse(true)

        row.hl = row:CreateTexture(nil, "HIGHLIGHT")
        row.hl:SetAllPoints()
        row.hl:SetColorTexture(1, 0.82, 0, 0.10)

        row.icon = row:CreateTexture(nil, "ARTWORK")
        row.icon:SetSize(15, 15)
        row.icon:SetPoint("LEFT", row, "LEFT", 0, 0)
        row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

        row.right = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.right:SetPoint("RIGHT", row, "RIGHT", 0, 0)
        row.right:SetJustifyH("RIGHT")

        row.left = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        row.left:SetPoint("LEFT", row.icon, "RIGHT", 5, 0)
        row.left:SetPoint("RIGHT", row.right, "LEFT", -6, 0)
        row.left:SetJustifyH("LEFT")
        row.left:SetWordWrap(false)

        row:SetScript("OnEnter", function(self)
            if self.itemID then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.itemID)
                GameTooltip:Show()
            elseif self.tooltipTitle then
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                local tr, tg, tb = 1, 0.82, 0
                if self.tooltipIsError then tr, tg, tb = 1, 0.4, 0.4 end
                GameTooltip:SetText(self.tooltipTitle, tr, tg, tb)
                if self.tooltipBody then
                    GameTooltip:AddLine(self.tooltipBody, 1, 1, 1, true)
                end
                GameTooltip:Show()
            end
        end)
        row:SetScript("OnLeave", function()
            GameTooltip:Hide()
        end)

        fishRowPool[index] = row
    end
    row.tooltipTitle = nil
    row.tooltipBody = nil
    row.tooltipIsError = nil
    return row
end

function HUD:SetScale(scale)
    scale = math.max(0.70, math.min(1.40, scale))
    if LuckyCatchDB and LuckyCatchDB.ui then
        LuckyCatchDB.ui.hudScale = scale
    end
    if frame then
        frame:SetScale(scale)
    end
end

function HUD:GetScale()
    return (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.hudScale) or 1.0
end

function HUD:ResetLayout()
    if LuckyCatchDB and LuckyCatchDB.ui then
        LuckyCatchDB.ui.hudWidth  = DEFAULT_W
        LuckyCatchDB.ui.hudHeight = DEFAULT_H
        LuckyCatchDB.ui.hudScale  = 1.0
        LuckyCatchDB.ui.hudPoint  = { "CENTER", "UIParent", "CENTER", 0, 180 }
    end
    RestoreLayout()
    self:Refresh()
end

function HUD:Init()
    if frame then return end
    EnsureUIDefaults()
    hadFishingPole = IsFishingPoleEquipped()

    frame = CreateFrame("Frame", "LuckyCatchHUD", UIParent, "BackdropTemplate")
    frame:SetClampedToScreen(true)
    frame:SetMovable(true)
    frame:SetResizable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")

    if frame.SetResizeBounds then
        frame:SetResizeBounds(MIN_W, MIN_H, MAX_W, MAX_H)
    elseif frame.SetMinResize then
        frame:SetMinResize(MIN_W, MIN_H)
        frame:SetMaxResize(MAX_W, MAX_H)
    end

    frame:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14,
        insets = { left = 3, right = 3, top = 3, bottom = 3 },
    })
    frame:SetBackdropColor(0.08, 0.07, 0.06, 0.92)
    frame:SetBackdropBorderColor(0.76, 0.64, 0.36, 0.95)

    frame:SetScript("OnDragStart", function(self)
        if not (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.hudLocked) then
            self:StartMoving()
        end
    end)
    frame:SetScript("OnDragStop", function(self)
        self:StopMovingOrSizing()
        SaveLayout()
    end)
    frame:SetScript("OnSizeChanged", function()
        HUD:Refresh()
    end)

    -- Classic WoW Header Bar
    local header = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    header:SetHeight(24)
    header:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -4)
    header:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -4, -4)
    header:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
    header:SetBackdropColor(0.18, 0.14, 0.08, 0.90)

    local headerLine = header:CreateTexture(nil, "ARTWORK")
    headerLine:SetHeight(1)
    headerLine:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
    headerLine:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
    headerLine:SetColorTexture(0.76, 0.64, 0.36, 0.65)

    local titleIcon = header:CreateTexture(nil, "ARTWORK")
    titleIcon:SetSize(16, 16)
    titleIcon:SetPoint("LEFT", header, "LEFT", 6, 0)
    titleIcon:SetTexture(FALLBACK_FISH_ICON)
    titleIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    local closeBtn = CreateFrame("Button", nil, header, "UIPanelCloseButton")
    closeBtn:SetSize(22, 22)
    closeBtn:SetPoint("RIGHT", header, "RIGHT", 0, 0)
    closeBtn:SetScript("OnClick", function()
        HUD:SetShown(false)
        NS:Print("HUD hidden. Cast Fishing or type |cffffd100/lc hud|r to show it again.")
    end)

    local bookBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    bookBtn:SetSize(44, 18)
    bookBtn:SetPoint("RIGHT", closeBtn, "LEFT", -2, 0)
    bookBtn:SetText("Guide")
    bookBtn:SetScript("OnClick", function()
        if NS.Encyclopedia then NS.Encyclopedia:Toggle() end
    end)

    local lockBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    lockBtn:SetSize(38, 18)
    lockBtn:SetPoint("RIGHT", bookBtn, "LEFT", -2, 0)

    -- Price Source Toggle Button (AH / Vend)
    local priceBtn = CreateFrame("Button", nil, header, "UIPanelButtonTemplate")
    priceBtn:SetSize(38, 18)
    priceBtn:SetPoint("RIGHT", lockBtn, "LEFT", -2, 0)
    priceBtn:SetScript("OnClick", function()
        if NS.Pricing and NS.Pricing.ToggleMode then
            NS.Pricing:ToggleMode()
        end
    end)
    priceBtn:SetScript("OnEnter", function(self)
        local isVend = NS.Pricing and NS.Pricing:IsVendorMode()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Price Source: " .. (isVend and "Vendor Sell" or "Auctionator (AH)"), 1, 0.82, 0)
        GameTooltip:AddLine("Click to toggle between Auctionator (AH) prices and Vendor sell prices.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    priceBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.priceBtn = priceBtn

    local title = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("LEFT", titleIcon, "RIGHT", 5, 0)
    title:SetPoint("RIGHT", priceBtn, "LEFT", -4, 0)
    title:SetJustifyH("LEFT")
    title:SetWordWrap(false)
    title:SetText("Lucky Catch")

    -- Bottom-right Resize Grip (hidden when locked)
    local resizeBtn = CreateFrame("Button", nil, frame)
    resizeBtn:SetSize(14, 14)
    resizeBtn:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -3, 3)
    resizeBtn:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeBtn:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeBtn:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resizeBtn:SetScript("OnMouseDown", function()
        if not (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.hudLocked) then
            frame:StartSizing("BOTTOMRIGHT")
        end
    end)
    resizeBtn:SetScript("OnMouseUp", function()
        frame:StopMovingOrSizing()
        SaveLayout()
        HUD:Refresh()
    end)
    frame.resizeBtn = resizeBtn

    local function UpdateLockVisuals()
        local locked = LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.hudLocked
        lockBtn:SetText(locked and "Unlk" or "Lock")
        resizeBtn:SetShown(not locked)
    end
    UpdateLockVisuals()

    lockBtn:SetScript("OnClick", function()
        if not LuckyCatchDB or not LuckyCatchDB.ui then return end
        LuckyCatchDB.ui.hudLocked = not LuckyCatchDB.ui.hudLocked
        UpdateLockVisuals()
        NS:Print(LuckyCatchDB.ui.hudLocked and "HUD locked." or "HUD unlocked (drag frame to move, corner grip to resize).")
    end)

    -- Top Status Lines
    local function AddLine(key, yOff, fontObj, leftPad)
        local fs = frame:CreateFontString(nil, "OVERLAY", fontObj or "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", frame, "TOPLEFT", leftPad or 10, yOff)
        fs:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, yOff)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        lines[key] = fs
        return fs
    end

    AddLine("skill", -33, "GameFontHighlight")

    -- Auto-hiding Skill-Up Progress Row (visible only while Fishing < 300)
    local levelRow = CreateFrame("Button", nil, frame)
    levelRow:SetHeight(16)
    levelRow:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -49)
    levelRow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -49)
    levelRow:EnableMouse(true)

    levelRow.hl = levelRow:CreateTexture(nil, "HIGHLIGHT")
    levelRow.hl:SetAllPoints()
    levelRow.hl:SetColorTexture(1, 0.82, 0, 0.08)

    lines.leveling = levelRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lines.leveling:SetAllPoints()
    lines.leveling:SetJustifyH("LEFT")
    lines.leveling:SetWordWrap(false)

    levelRow:SetScript("OnEnter", function(self)
        if not NS.CatchLogger or not NS.CatchLogger.GetSkillProgress then return end
        local sp = NS.CatchLogger:GetSkillProgress()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Fishing Skill-Up Tracker", 1, 0.82, 0)
        GameTooltip:AddLine(string.format("Base Skill: %d / %d (Max 300)", sp.base, sp.max), 1, 1, 1)
        if sp.isAtRankCap and sp.capAdvice then
            GameTooltip:AddLine(sp.capAdvice, 1, 0.82, 0, true)
        else
            GameTooltip:AddLine(string.format("Catches since last +1: %d (Est. ~%d/pt)", sp.catchesSinceLastUp, sp.estNextCatches), 0.9, 0.9, 0.9)
            if sp.avgCatchesPerUp then
                GameTooltip:AddLine(string.format("Your observed average: %.1f catches/pt (%d logged)", sp.avgCatchesPerUp, sp.totalUps), 0.54, 0.81, 0.94)
            end
            if sp.max > sp.base and sp.max < 300 then
                GameTooltip:AddLine(string.format("Est. catches to %d cap: ~%d", sp.max, sp.estToRankCap), 0.8, 0.8, 0.8)
            end
            GameTooltip:AddLine(string.format("Est. catches to 300: ~%d", sp.estToMax), 0.8, 0.8, 0.8)
        end
        if sp.history and #sp.history > 0 then
            GameTooltip:AddLine(" ")
            GameTooltip:AddLine("Recent Skill-Ups:", 1, 0.82, 0)
            for i = 1, math.min(5, #sp.history) do
                local h = sp.history[i]
                local cTxt = (h.catches and h.catches > 0) and (h.catches .. " catches") or (h.source or "Other")
                GameTooltip:AddLine(string.format("  Skill %d — %s (%s)", h.skill, cTxt, h.zone or ""), 0.85, 0.85, 0.85)
            end
        end
        GameTooltip:Show()
    end)
    levelRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
    levelRow:Hide()
    frame.levelRow = levelRow

    AddLine("zone", -50, "GameFontHighlightSmall")

    -- Lure row with icon + hover tooltip
    local lureRow = CreateFrame("Button", nil, frame)
    lureRow:SetHeight(17)
    lureRow:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -66)
    lureRow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -66)
    lureRow:EnableMouse(true)
    lureRow:SetScript("OnEnter", function(self)
        if self.itemID then
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(self.itemID)
            GameTooltip:Show()
        end
    end)
    lureRow:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.lureRow = lureRow

    lureIcon = lureRow:CreateTexture(nil, "ARTWORK")
    lureIcon:SetSize(15, 15)
    lureIcon:SetPoint("LEFT", lureRow, "LEFT", 0, 0)
    lureIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)

    lines.lure = lureRow:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lines.lure:SetPoint("LEFT", lureIcon, "RIGHT", 5, 0)
    lines.lure:SetPoint("RIGHT", lureRow, "RIGHT", 0, 0)
    lines.lure:SetJustifyH("LEFT")
    lines.lure:SetWordWrap(false)

    AddLine("window", -85, "GameFontHighlightSmall")

    -- Dynamic divider & paged section bar (re-anchored in Refresh below buff rows)
    local div = frame:CreateTexture(nil, "ARTWORK")
    div:SetHeight(1)
    div:SetColorTexture(0.76, 0.64, 0.36, 0.35)
    frame.div = div

    local sectionBar = CreateFrame("Frame", nil, frame)
    sectionBar:SetHeight(18)
    frame.sectionBar = sectionBar

    local nextBtn = CreateFrame("Button", nil, sectionBar, "UIPanelButtonTemplate")
    nextBtn:SetSize(20, 16)
    nextBtn:SetPoint("RIGHT", sectionBar, "RIGHT", 0, 0)
    nextBtn:SetText(">")
    nextBtn:SetScript("OnClick", function() SetPage(currentPage + 1) end)
    nextBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Next HUD Page", 1, 0.82, 0)
        GameTooltip:AddLine("Cycle between Top Zone Catches, Current Session, and All-Time Catches.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    nextBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local prevBtn = CreateFrame("Button", nil, sectionBar, "UIPanelButtonTemplate")
    prevBtn:SetSize(20, 16)
    prevBtn:SetPoint("RIGHT", nextBtn, "LEFT", -2, 0)
    prevBtn:SetText("<")
    prevBtn:SetScript("OnClick", function() SetPage(currentPage - 1) end)
    prevBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Previous HUD Page", 1, 0.82, 0)
        GameTooltip:AddLine("Cycle between Top Zone Catches, Current Session, and All-Time Catches.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    prevBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.prevBtn = prevBtn

    -- End Session button (shown only on Page 2: Current Session)
    local endBtn = CreateFrame("Button", nil, sectionBar, "UIPanelButtonTemplate")
    endBtn:SetSize(36, 16)
    endBtn:SetPoint("RIGHT", prevBtn, "LEFT", -4, 0)
    endBtn:SetText("End")
    endBtn:SetScript("OnClick", EndCurrentSession)
    endBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("End Current Session", 1, 0.82, 0)
        GameTooltip:AddLine("Prints a session recap to chat and resets current session casts, loot, and Gold/hr. All-time stats stay saved.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    endBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    endBtn:Hide()
    frame.endBtn = endBtn

    lines.fishHeader = sectionBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    lines.fishHeader:SetPoint("LEFT", sectionBar, "LEFT", 0, 0)
    lines.fishHeader:SetPoint("RIGHT", prevBtn, "LEFT", -6, 0)
    lines.fishHeader:SetJustifyH("LEFT")
    lines.fishHeader:SetWordWrap(false)

    -- Session / All-Time footer anchored to bottom so it stays pinned as you resize
    local footerDiv = frame:CreateTexture(nil, "ARTWORK")
    footerDiv:SetHeight(1)
    footerDiv:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 24)
    footerDiv:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -10, 24)
    footerDiv:SetColorTexture(0.76, 0.64, 0.36, 0.35)

    lines.session = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    lines.session:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 10, 8)
    lines.session:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -20, 8)
    lines.session:SetJustifyH("LEFT")
    lines.session:SetWordWrap(false)

    RestoreLayout()
    local shouldShow = not (LuckyCatchDB and LuckyCatchDB.ui and LuckyCatchDB.ui.showHUD == false)
    frame:SetShown(shouldShow)
    self:Refresh()
end

function HUD:SetShown(show)
    if not frame then self:Init() end
    if LuckyCatchDB and LuckyCatchDB.ui then
        LuckyCatchDB.ui.showHUD = show and true or false
    end
    frame:SetShown(show)
    if show then self:Refresh() end
end

function HUD:Toggle()
    if not frame then self:Init() end
    self:SetShown(not frame:IsShown())
end

function HUD:Refresh()
    if not frame or not frame:IsShown() then return end

    local st = NS.SkillTracker:GetSnapshot()
    local tw = NS.TimeWindows:GetSnapshot()
    local z  = NS:GetCurrentZoneInfo()
    local ss = NS.CatchLogger:GetSessionSummary()
    local sp = (NS.CatchLogger and NS.CatchLogger.GetSkillProgress) and NS.CatchLogger:GetSkillProgress() or nil
    local isVendor = NS.Pricing and NS.Pricing:IsVendorMode()

    if frame.priceBtn then
        frame.priceBtn:SetText(isVendor and "Vend" or "AH")
    end

    -- 1. Skill vs Zone Cap
    local skillColor = "|cffffd100"
    local capNote = ""
    if z.minSkill then
        if st.total >= z.noMissSkill then
            skillColor = "|cff1eff00"
            capNote = " |cff1eff00(100%)|r"
        elseif st.total >= z.minSkill then
            skillColor = "|cffffff00"
            capNote = string.format(" |cffffff00(-%d cap)|r", z.noMissSkill - st.total)
        else
            skillColor = "|cffff3333"
            capNote = string.format(" |cffff3333(-%d min)|r", z.minSkill - st.total)
        end
    end
    lines.skill:SetText(string.format("Skill: %s%d|r |cffaaaaaa(%d/%d)|r%s",
        skillColor, st.total, st.base, st.max, capNote))

    -- 1b. Auto-Hiding Skill-Up Progress Row (only shown while base > 0 and base < 300)
    local yShift = 0
    if sp and sp.base > 0 and not sp.isMaxed then
        frame.levelRow:Show()
        yShift = 17
        if sp.isAtRankCap then
            lines.leveling:SetText("|cffffff00" .. (sp.capAdvice or ("Capped at " .. sp.max .. "! Train next rank.")) .. "|r")
        else
            local sessTag = (sp.sessionUps and sp.sessionUps > 0)
                and (" • |cff1eff00+" .. sp.sessionUps .. " sess|r")
                or ""
            lines.leveling:SetText(string.format("Leveling: |cff89CFF0%d/~%d|r catches%s",
                sp.catchesSinceLastUp, sp.estNextCatches, sessTag))
        end
    else
        frame.levelRow:Hide()
    end

    -- Re-anchor rows below skill/leveling cleanly
    lines.zone:ClearAllPoints()
    lines.zone:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -50 - yShift)
    lines.zone:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -50 - yShift)

    frame.lureRow:ClearAllPoints()
    frame.lureRow:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -66 - yShift)
    frame.lureRow:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -66 - yShift)

    lines.window:ClearAllPoints()
    lines.window:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -85 - yShift)
    lines.window:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, -85 - yShift)

    -- 2. Zone
    local bracket = z.minSkill and string.format(" |cffaaaaaa[%d/%d]|r", z.minSkill, z.noMissSkill) or ""
    lines.zone:SetText("Zone: |cffffd100" .. z.name .. "|r" .. bracket)

    -- 3. Lure / Bag Suggestion + Icon
    frame.lureRow.itemID = nil
    if st.lureName and st.lureRemaining > 0 then
        local activeItemID = nil
        for _, l in ipairs(NS.EnhancementsDB.Lures) do
            if l.name == st.lureName then activeItemID = l.itemID break end
        end
        frame.lureRow.itemID = activeItemID
        lureIcon:SetTexture(GetSafeIcon(activeItemID, 134294))
        lureIcon:Show()
        lines.lure:SetText(string.format("Lure: |cff1eff00%s|r (%s)", st.lureName, NS:FormatDuration(st.lureRemaining)))
    else
        local rec = NS.SkillTracker:GetRecommendedLure(z)
        if rec then
            frame.lureRow.itemID = rec.itemID
            lureIcon:SetTexture(GetSafeIcon(rec.itemID, 134294))
            lureIcon:Show()
            lines.lure:SetText(string.format("Use: |cffffd100%s|r (+%d, x%d)", rec.name, rec.bonus, rec.count))
        else
            lureIcon:SetTexture(134294)
            lureIcon:Show()
            lines.lure:SetText("Lure: |cff888888None active|r")
        end
    end

    -- 4. Time Window & Season
    local shortSeason = (tw.season == "winter") and "Winter" or "Summer"
    lines.window:SetText(string.format("Window: %s |cffaaaaaa(%s)|r • %s",
        tw.blockLabel:match("^(%S+)") or tw.blockLabel,
        NS:FormatDuration(tw.secondsToNextBlock),
        shortSeason))

    -- 4b. Active Fishing Buffs (each buff gets its own row with icon & live timer)
    local buffStartY = -102 - yShift
    local numBuffRows = 0

    if #st.activeAuras > 0 then
        numBuffRows = #st.activeAuras
        for i, a in ipairs(st.activeAuras) do
            local r = AcquireBuffRow(i)
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, buffStartY - ((i - 1) * 18))
            r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, buffStartY - ((i - 1) * 18))

            r.spellId = a.spellId
            r.icon:SetTexture(a.icon or FALLBACK_FISH_ICON)
            r.icon:Show()

            r.left:ClearAllPoints()
            r.left:SetPoint("LEFT", r.icon, "RIGHT", 5, 0)
            r.left:SetPoint("RIGHT", r.right, "LEFT", -6, 0)

            local color = (a.kind == "camp") and "|cff1eff00" or "|cffffd100"
            r.left:SetText(color .. a.name .. "|r")
            r.right:SetText(a.remaining and NS:FormatDuration(a.remaining) or "|cff1eff00Active|r")
            r:Show()
        end
    else
        numBuffRows = 1
        local r = AcquireBuffRow(1)
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, buffStartY)
        r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, buffStartY)
        r.spellId = nil
        r.icon:Hide()
        r.left:ClearAllPoints()
        r.left:SetPoint("LEFT", r, "LEFT", 0, 0)
        r.left:SetPoint("RIGHT", r, "RIGHT", 0, 0)
        r.left:SetText("Buffs: |cff888888None active|r")
        r.right:SetText("")
        r:Show()
    end

    for i = numBuffRows + 1, #buffRowPool do
        buffRowPool[i]:Hide()
    end

    -- 5. Dynamic Divider, Paged Section Header & Rows
    local divY = buffStartY - (numBuffRows * 18) - 2
    frame.div:ClearAllPoints()
    frame.div:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, divY)
    frame.div:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, divY)

    local barY = divY - 4
    frame.sectionBar:ClearAllPoints()
    frame.sectionBar:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, barY)
    frame.sectionBar:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, barY)

    lines.fishHeader:ClearAllPoints()
    lines.fishHeader:SetPoint("LEFT", frame.sectionBar, "LEFT", 0, 0)
    if currentPage == 2 then
        frame.endBtn:Show()
        if ss.casts > 0 then
            frame.endBtn:Enable()
        else
            frame.endBtn:Disable()
        end
        lines.fishHeader:SetPoint("RIGHT", frame.endBtn, "LEFT", -4, 0)
    else
        frame.endBtn:Hide()
        lines.fishHeader:SetPoint("RIGHT", frame.prevBtn, "LEFT", -6, 0)
    end

    local fishStartY = barY - 20
    local availHeight = frame:GetHeight() - math.abs(fishStartY) - 28
    local maxVisible = math.max(0, math.floor(availHeight / 18))

    local shownRows = 0
    local sessEsc = ss.escapes or 0
    local sessEscPct = ss.casts > 0 and math.floor((sessEsc / ss.casts) * 100 + 0.5) or 0
    local sessEscText = sessEsc > 0
        and string.format(" • |cffff6666%d esc (%d%%)|r", sessEsc, sessEscPct)
        or " • |cff1eff000 esc|r"
    local footerText = string.format("Sess: |cffffffff%d|r%s • %s |cffaaaaaa(%s/hr)|r",
        ss.casts, sessEscText, NS:FormatMoney(ss.totalValue), NS:FormatMoney(ss.goldPerHour))

    if currentPage == 1 then
        lines.fishHeader:SetText("Top Zone Catches (1/3)")
        local ranked = NS.Pricing:GetZoneFishRanked(z)

        if maxVisible > 0 then
            if #ranked == 0 then
                shownRows = 1
                local r = AcquireFishRow(1)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY)
                r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY)
                r.itemID = nil
                r.icon:SetTexture(FALLBACK_FISH_ICON)
                r.left:SetText("|cff888888No fish table for this zone.|r")
                r.right:SetText("")
                r:Show()
            else
                shownRows = math.min(#ranked, maxVisible)
                for i = 1, shownRows do
                    local entry = ranked[i]
                    local r = AcquireFishRow(i)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY - ((i - 1) * 18))
                    r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY - ((i - 1) * 18))

                    r.itemID = entry.fish.itemID
                    r.icon:SetTexture(GetSafeIcon(entry.fish.itemID, FALLBACK_FISH_ICON))
                    r.left:SetText(string.format("%s [%s]", entry.fish.name, entry.status.coloredLabel))
                    r.right:SetText(NS:FormatMoney(entry.valuation and entry.valuation.rawPrice))
                    r:Show()
                end
            end
        end

    elseif currentPage == 2 then
        lines.fishHeader:SetText(frame:GetWidth() < 280 and "Session (2/3)" or "Current Session (2/3)")
        local lootList = {}
        for _, entry in pairs(ss.items) do
            table.insert(lootList, entry)
        end
        if ss.coinCopper and ss.coinCopper > 0 then
            table.insert(lootList, {
                isCoin = true,
                name = "Coin (Opened Boxes)",
                count = ss.openedCount or 1,
                value = ss.coinCopper,
            })
        end
        table.sort(lootList, function(a, b)
            if a.value ~= b.value then return a.value > b.value end
            if a.count ~= b.count then return a.count > b.count end
            return (a.name or "") < (b.name or "")
        end)

        if sessEsc > 0 then
            table.insert(lootList, {
                isEscape = true,
                name = "Fish Got Away",
                count = sessEsc,
                pct = sessEscPct,
            })
        end

        if maxVisible > 0 then
            if #lootList == 0 then
                shownRows = 1
                local r = AcquireFishRow(1)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY)
                r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY)
                r.itemID = nil
                r.icon:SetTexture(FALLBACK_FISH_ICON)
                r.left:SetText("|cff888888No catches logged this session yet.|r")
                r.right:SetText("")
                r:Show()
            else
                shownRows = math.min(#lootList, maxVisible)
                for i = 1, shownRows do
                    local entry = lootList[i]
                    local r = AcquireFishRow(i)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY - ((i - 1) * 18))
                    r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY - ((i - 1) * 18))

                    if entry.isEscape then
                        r.itemID = nil
                        r.tooltipIsError = true
                        r.tooltipTitle = "Fish Got Away (Session)"
                        r.tooltipBody = string.format("%d of %d casts escaped (%.1f%%) due to fishing skill check.",
                            sessEsc, ss.casts, ss.escapeRate or 0)
                        r.icon:SetTexture(FALLBACK_FISH_ICON)
                        r.left:SetText(string.format("|cffff6666%s|r |cffffd100x%d|r |cffaaaaaa(%d%%)|r",
                            entry.name, entry.count, entry.pct))
                        r.right:SetText("|cffff6666Escaped|r")
                    elseif entry.isCoin then
                        r.itemID = nil
                        r.tooltipTitle = "Coin From Opened Boxes"
                        r.tooltipBody = string.format("Raw currency looted from %d fishing container(s) opened this session.",
                            ss.openedCount or 1)
                        r.icon:SetTexture(ICON_COIN)
                        r.left:SetText("|cffffd700" .. entry.name .. "|r")
                        r.right:SetText(NS:FormatMoney(entry.value))
                    else
                        local pct = ss.casts > 0 and math.floor((entry.count / ss.casts) * 100 + 0.5) or 0
                        r.itemID = entry.itemID
                        r.icon:SetTexture(GetSafeIcon(entry.itemID, FALLBACK_FISH_ICON))
                        r.left:SetText(string.format("%s |cffffd100x%d|r |cffaaaaaa(%d%%)|r", entry.name, entry.count, pct))
                        r.right:SetText(NS:FormatMoney(entry.value))
                    end
                    r:Show()
                end
            end
        end

    else
        lines.fishHeader:SetText("All-Time Catches (3/3)")
        local totalsByID = {}
        local totalAllCasts = (LuckyCatchDB and LuckyCatchDB.catches and LuckyCatchDB.catches.totalCasts) or 0
        local totalAllValue = 0
        local zoneCount = 0

        if LuckyCatchDB and LuckyCatchDB.catches and LuckyCatchDB.catches.zones then
            for _, zData in pairs(LuckyCatchDB.catches.zones) do
                if zData.casts and zData.casts > 0 then
                    zoneCount = zoneCount + 1
                    for itemID, qty in pairs(zData.items or {}) do
                        totalsByID[itemID] = (totalsByID[itemID] or 0) + qty
                    end
                end
            end
        end

        local allList = {}
        for itemID, qty in pairs(totalsByID) do
            local name = (NS.FishByID and NS.FishByID[itemID] and NS.FishByID[itemID].name)
                or (C_Item and C_Item.GetItemInfo and C_Item.GetItemInfo(itemID))
                or ("Item " .. tostring(itemID))
            local unitPrice = (NS.Pricing and NS.Pricing:GetItemPrice(itemID)) or 0
            local val = unitPrice * qty
            totalAllValue = totalAllValue + val
            table.insert(allList, {
                itemID = itemID,
                name = name,
                count = qty,
                value = val,
            })
        end

        table.sort(allList, function(a, b)
            if a.value ~= b.value then return a.value > b.value end
            if a.count ~= b.count then return a.count > b.count end
            return (a.name or "") < (b.name or "")
        end)

        local allEscapes, allEscRate = 0, 0
        if NS.CatchLogger and NS.CatchLogger.GetAllTimeEscapes then
            allEscapes, allEscRate = NS.CatchLogger:GetAllTimeEscapes()
        end
        local allEscPct = math.floor(allEscRate + 0.5)

        if allEscapes > 0 then
            table.insert(allList, {
                isEscape = true,
                name = "Fish Got Away",
                count = allEscapes,
                pct = allEscPct,
            })
        end

        local allEscText = allEscapes > 0
            and string.format(" • |cffff6666%d esc (%d%%)|r", allEscapes, allEscPct)
            or " • |cff1eff000 esc|r"
        footerText = string.format("All: |cffffffff%d|r%s • %s |cffaaaaaa(%dz)|r",
            totalAllCasts, allEscText, NS:FormatMoney(totalAllValue), zoneCount)

        if maxVisible > 0 then
            if #allList == 0 then
                shownRows = 1
                local r = AcquireFishRow(1)
                r:ClearAllPoints()
                r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY)
                r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY)
                r.itemID = nil
                r.icon:SetTexture(FALLBACK_FISH_ICON)
                r.left:SetText("|cff888888No all-time catches logged yet.|r")
                r.right:SetText("")
                r:Show()
            else
                shownRows = math.min(#allList, maxVisible)
                for i = 1, shownRows do
                    local entry = allList[i]
                    local r = AcquireFishRow(i)
                    r:ClearAllPoints()
                    r:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, fishStartY - ((i - 1) * 18))
                    r:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -10, fishStartY - ((i - 1) * 18))

                    if entry.isEscape then
                        r.itemID = nil
                        r.tooltipIsError = true
                        r.tooltipTitle = "Fish Got Away (All-Time)"
                        r.tooltipBody = string.format("%d of %d total casts escaped (%.1f%%) across all logged zones.",
                            allEscapes, totalAllCasts, allEscRate)
                        r.icon:SetTexture(FALLBACK_FISH_ICON)
                        r.left:SetText(string.format("|cffff6666%s|r |cffffd100x%d|r |cffaaaaaa(%d%%)|r",
                            entry.name, entry.count, entry.pct))
                        r.right:SetText("|cffff6666Escaped|r")
                    else
                        local pct = totalAllCasts > 0 and math.floor((entry.count / totalAllCasts) * 100 + 0.5) or 0
                        r.itemID = entry.itemID
                        r.icon:SetTexture(GetSafeIcon(entry.itemID, FALLBACK_FISH_ICON))
                        r.left:SetText(string.format("%s |cffffd100x%d|r |cffaaaaaa(%d%%)|r", entry.name, entry.count, pct))
                        r.right:SetText(NS:FormatMoney(entry.value))
                    end
                    r:Show()
                end
            end
        end
    end

    for i = shownRows + 1, #fishRowPool do
        fishRowPool[i]:Hide()
    end

    -- 6. Footer
    lines.session:SetText(footerText)
end

-- Auto-show on Fishing cast & auto-hide when unequipping a fishing pole
local autoVisWatcher = CreateFrame("Frame")
autoVisWatcher:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
autoVisWatcher:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
autoVisWatcher:RegisterEvent("PLAYER_ENTERING_WORLD")

autoVisWatcher:SetScript("OnEvent", function(_, event, arg1, arg2, arg3, _, arg5)
    if event == "PLAYER_ENTERING_WORLD" then
        hadFishingPole = IsFishingPoleEquipped()
        return
    end

    if event == "PLAYER_EQUIPMENT_CHANGED" then
        if arg1 ~= 16 then return end -- MainHandSlot only
        local hasPole = IsFishingPoleEquipped()
        if hasPole then
            hadFishingPole = true
        elseif hadFishingPole and not unequipCheckPending then
            unequipCheckPending = true
            C_Timer.After(0.25, function()
                unequipCheckPending = false
                if IsFishingPoleEquipped() then
                    hadFishingPole = true
                else
                    hadFishingPole = false
                    if frame and frame:IsShown() then
                        HUD:SetShown(false)
                    end
                end
            end)
        end
        return
    end

    if event == "UNIT_SPELLCAST_CHANNEL_START" then
        if arg1 ~= "player" then return end
        local spellID = (type(arg3) == "number" and arg3) or (type(arg5) == "number" and arg5) or nil
        local spellName = (type(arg2) == "string" and not arg2:find("^Cast%-")) and arg2 or nil
        if not IsFishingCast(spellID, spellName) then return end
        hadFishingPole = IsFishingPoleEquipped()
        if not frame then HUD:Init() end
        if frame and not frame:IsShown() then
            HUD:SetShown(true)
        end
    end
end)

NS:RegisterCallback("READY", function() HUD:Init() end)
NS:RegisterCallback("SKILL_UPDATED", function() HUD:Refresh() end)
NS:RegisterCallback("ZONE_UPDATED", function() HUD:Refresh() end)
NS:RegisterCallback("SESSION_UPDATED", function() HUD:Refresh() end)
NS:RegisterCallback("PRICE_MODE_UPDATED", function() HUD:Refresh() end)