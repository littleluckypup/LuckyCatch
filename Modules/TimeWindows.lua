local _, NS = ...

local TW = {}
NS.TimeWindows = TW

local BLOCKS = {
    { key = "b00", startH = 0,  endH = 6,  label = "00:00-06:00 (Night)" },
    { key = "b06", startH = 6,  endH = 12, label = "06:00-12:00 (Morning)" },
    { key = "b12", startH = 12, endH = 18, label = "12:00-18:00 (Afternoon)" },
    { key = "b18", startH = 18, endH = 24, label = "18:00-00:00 (Evening)" },
}

local STATUS_STYLES = {
    peak      = { label = "PEAK",       coloredLabel = "|cff00ff00PEAK|r",       priority = 4 },
    normal    = { label = "ACTIVE",     coloredLabel = "|cff89CFF0ACTIVE|r",     priority = 3 },
    low       = { label = "LOW",        coloredLabel = "|cffffff00LOW|r",        priority = 2 },
    none      = { label = "INACTIVE",   coloredLabel = "|cffff5555INACTIVE|r",   priority = 1 },
    offseason = { label = "OFF-SEASON", coloredLabel = "|cff888888OFF-SEASON|r", priority = 0 },
}

function TW:GetCurrentBlock()
    local hour, minute = GetGameTime()
    hour = hour or 0
    minute = minute or 0

    local blockIndex = math.floor(hour / 6) + 1
    local block = BLOCKS[blockIndex] or BLOCKS[1]
    local secondsInBlock = ((hour - block.startH) * 3600) + (minute * 60)
    local secondsRemaining = (6 * 3600) - secondsInBlock

    return block, secondsRemaining, hour, minute
end

-- Sep 23 through Mar 20 -> "winter" (Winter Squid)
-- Mar 21 through Sep 22 -> "summer" (Summer Bass)
function TW:GetCurrentSeason()
    local cal = C_DateAndTime.GetCurrentCalendarTime()
    local m = cal and cal.month or 1
    local d = cal and cal.monthDay or 1

    local isSummer = (m > 3 and m < 9)
        or (m == 3 and d >= 21)
        or (m == 9 and d <= 22)

    if isSummer then
        return "summer", "Summer (Summer Bass)"
    else
        return "winter", "Winter (Winter Squid)"
    end
end

-- Stranglethorn Fishing Extravaganza: Sunday 14:00 - 16:00 server time
-- weekday: 1 = Sunday .. 7 = Saturday
function TW:GetExtravaganzaInfo()
    local cal = C_DateAndTime.GetCurrentCalendarTime()
    local weekday = cal and cal.weekday or 1
    local hour, minute = GetGameTime()
    hour = hour or 0
    minute = minute or 0

    local currentWeekSec = ((weekday - 1) * 86400) + (hour * 3600) + (minute * 60)
    local startSec = 14 * 3600 -- Sunday 14:00
    local endSec   = 16 * 3600 -- Sunday 16:00

    if currentWeekSec >= startSec and currentWeekSec < endSec then
        local left = endSec - currentWeekSec
        return true, left, "|cff00ff00LIVE NOW (" .. NS:FormatDuration(left) .. " left)|r"
    end

    local diff = startSec - currentWeekSec
    if diff <= 0 then
        diff = diff + (7 * 86400)
    end

    local days = math.floor(diff / 86400)
    local hours = math.floor((diff % 86400) / 3600)
    local mins = math.floor((diff % 3600) / 60)
    local text = days > 0
        and string.format("%dd %dh %dm", days, hours, mins)
        or string.format("%dh %dm", hours, mins)

    return false, diff, text
end

function TW:GetFishStatus(fish)
    if not fish then return STATUS_STYLES.normal end

    -- Special check for Extravaganza-only fish
    if fish.key == "speckled_tastyfish" then
        local isLive = self:GetExtravaganzaInfo()
        if isLive then return STATUS_STYLES.peak end
        return { label = "SUN 14-16", coloredLabel = "|cffaaaaaaSUN 14-16|r", priority = 0 }
    end

    -- Season check
    local season = self:GetCurrentSeason()
    if fish.season and fish.season ~= "all" and fish.season ~= season then
        return STATUS_STYLES.offseason
    end

    -- Time-of-day check
    local block = self:GetCurrentBlock()
    local rate = (fish.timeBlocks and fish.timeBlocks[block.key]) or "normal"
    return STATUS_STYLES[rate] or STATUS_STYLES.normal
end

function TW:GetSnapshot()
    local block, secLeft, hour, minute = self:GetCurrentBlock()
    local season, seasonLabel = self:GetCurrentSeason()
    local isExLive, exSec, exText = self:GetExtravaganzaInfo()

    return {
        hour = hour,
        minute = minute,
        blockKey = block.key,
        blockLabel = block.label,
        secondsToNextBlock = secLeft,
        season = season,
        seasonLabel = seasonLabel,
        extravaganzaLive = isExLive,
        extravaganzaSeconds = exSec,
        extravaganzaText = exText,
    }
end