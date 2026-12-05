local _, NS = ...

NS.EnhancementsDB = {
    -----------------------------------------------------------------------
    -- FISHING POLES
    -----------------------------------------------------------------------
    Poles = {
        { itemID = 6256,   name = "Fishing Pole",                       bonus = 0,  reqSkill = 1,   reqLevel = 1,  source = "Fishing Supply vendors (standard starter pole)." },
        { itemID = 12225,  name = "Blump Family Fishing Pole",          bonus = 3,  reqSkill = 1,   reqLevel = 1,  source = "Alliance Quest: The Family and the Fishing Pole (Darkshore)." },
        { itemID = 6365,   name = "Strong Fishing Pole",                bonus = 5,  reqSkill = 10,  reqLevel = 5,  source = "Fishing Supply vendors." },
        { itemID = 6366,   name = "Darkwood Fishing Pole",              bonus = 15, reqSkill = 50,  reqLevel = 20, source = "Rare world drop / chest (inland Classic waters)." },
        { itemID = 285094, name = "Ravaged Fishing Pole",               bonus = 15, reqSkill = 50,  reqLevel = 20, isForeverNew = true, source = "Drops from Lord Angler (Lvl 44 rare near Nat Pagle, Dustwallow Marsh)." },
        { itemID = 6367,   name = "Big Iron Fishing Pole",              bonus = 20, reqSkill = 100, reqLevel = 25, source = "Shellfish Traps off SW Desolace coast (~1% drop, BoE — check AH)." },
        { itemID = 19022,  name = "Nat Pagle's Extreme Angler FC-5000", bonus = 25, reqSkill = 100, reqLevel = 44, faction = "Horde", source = "Horde Quest: Snapjaws, Mon! (Revantusk Village, The Hinterlands)." },
        { itemID = 19970,  name = "Arcanite Fishing Pole",              bonus = 35, reqSkill = 300, reqLevel = 1,  source = "Stranglethorn Fishing Extravaganza reward (Jang, Booty Bay 26.7, 76.4)." },
    },

    -----------------------------------------------------------------------
    -- LURES (Temporary Main-Hand Pole Enchants — Do Not Stack)
    -----------------------------------------------------------------------
    Lures = {
        { itemID = 6529,   name = "Shiny Bauble",              bonus = 25,  duration = 600, reqSkill = 1,   enchantID = 263, source = "Fishing Supply vendors (50c)." },
        { itemID = 259846, name = "Wide-Brimmed Fishing Hat",  bonus = 25,  duration = 600, reqSkill = 1,   cooldown = 600, isForeverNew = true, isEquipUse = true, source = "On-use free +25 lure (10m CD). Quest: Summer Frontier Fishery." },
        { itemID = 6530,   name = "Nightcrawlers",             bonus = 50,  duration = 600, reqSkill = 50,  enchantID = 264, source = "Fishing Supply vendors (1s) & occasional undead drops." },
        { itemID = 6811,   name = "Aquadynamic Fish Lens",     bonus = 50,  duration = 600, reqSkill = 50,  enchantID = 264, source = "Fishing Rack camp object / Engineering." },
        { itemID = nil,    name = "Camper's Lure",             bonus = 60,  duration = 300, reqSkill = 50,  isForeverNew = true, source = "Provided free by Fishing Rack & Fishing Hut camp objects." },
        { itemID = 6532,   name = "Bright Baubles",            bonus = 75,  duration = 600, reqSkill = 100, enchantID = 265, source = "Fishing Supply vendors (2s 50c) / Fishing Rack." },
        { itemID = 7307,   name = "Flesh Eating Worm",         bonus = 75,  duration = 600, reqSkill = 100, enchantID = 265, source = "Drops from Rotted One in Duskwood." },
        { itemID = 6533,   name = "Aquadynamic Fish Attractor",bonus = 100, duration = 300, reqSkill = 100, enchantID = 266, source = "Engineering (150) / limited vendor stock (2s 50c)." },
    },

    -----------------------------------------------------------------------
    -- PERMANENT GEAR & ENCHANTS
    -----------------------------------------------------------------------
    GearAndEnchants = {
        { itemID = 19972, name = "Lucky Fishing Hat",                 bonus = 5, slot = "Head",   reqSkill = 1,   source = "Stranglethorn Fishing Extravaganza (Keefer's Angelfish turn-in)." },
        { itemID = 19969, name = "Nat Pagle's Extreme Anglin' Boots", bonus = 5, slot = "Feet",   reqSkill = 1,   source = "Stranglethorn Fishing Extravaganza (Brownell's Blue Striped Racer)." },
        { itemID = 19971, name = "High Test Eternium Fishing Line",   bonus = 5, slot = "Pole",   reqSkill = 150, enchantID = 2603, source = "Permanent pole enchant. Extravaganza (Dezian Queenfish turn-in)." },
        { spellID = 13620, name = "Enchant Gloves - Fishing",         bonus = 2, slot = "Hands",  reqSkill = 1,   enchantID = 846,  source = "Enchanting (1x Soul Dust, 3x Blackmouth Oil)." },
        {
            itemID = nil,
            name = "Spearfisher's Waders",
            bonus = 8,
            slot = "Legs",
            reqLevel = 53,
            unverified = true,
            source = "[Unverified in 1.60.1] Early guides listed +8 Fishing, but live item data shows Agi/Int/Dodge — check tooltip in-game.",
        },
    },

    -----------------------------------------------------------------------
    -- FISHING FOODS & BUFF CONSUMABLES (Reworked in Forever)
    -----------------------------------------------------------------------
    FoodsAndConsumables = {
        { itemID = 6316,   name = "Loch Frenzy Delight",     bonus = 3,  duration = 900,  reqLevel = 5,  xpBonus = 5, source = "Cooking 50 (Raw Loch Frenzy + Mild Spices). +3 Fishing & +5% kill XP (15m)." },
        { itemID = 5476,   name = "Fillet of Frenzy",        bonus = 5,  duration = 900,  reqLevel = 5,  xpBonus = 5, source = "Cooking 50 (Soft Frenzy Flesh + Mild Spices). +5 Fishing & +5% kill XP (15m)." },
        { itemID = 4593,   name = "Bristle Whisker Catfish", bonus = 8,  duration = 900,  reqLevel = 15, xpBonus = 5, source = "Cooking 100 (Raw Bristle Whisker Catfish). +8 Fishing & +5% kill XP (15m)." },
        { itemID = 4594,   name = "Rockscale Cod",           bonus = 12, duration = 900,  reqLevel = 25, xpBonus = 5, source = "Cooking 175 (Raw Rockscale Cod). +12 Fishing & +5% kill XP (15m)." },
        { itemID = 13930,  name = "Filet of Redgill",        bonus = 18, duration = 900,  reqLevel = 35, xpBonus = 5, source = "Cooking 225 (Raw Redgill). +18 Fishing & +5% kill XP (15m)." },
        { itemID = 8957,   name = "Spinefin Halibut",        bonus = 18, duration = 900,  reqLevel = 45, xpBonus = 5, source = "Cooking 225 (Raw Spinefin Halibut). +18 Fishing & +5% kill XP (15m)." },
        { itemID = 286732, name = "Shiny Silver Coin",       bonus = 30, duration = 1800, reqLevel = 1,  isForeverNew = true, source = "Bottles and Baubles (sold by Lee Brown, Goldshire). +30 Fishing for 30m — stacks with gear & lures!" },
    },

    -----------------------------------------------------------------------
    -- FISHING CAMP OBJECTS (Forever Exclusive — Shared 1-Hour Cooldown)
    -----------------------------------------------------------------------
    CampObjects = {
        {
            itemID = nil, -- Auto-discovered by name
            name = "Fish Bowl",
            reqSkill = 20,
            duration = 3600,
            cooldown = 3600,
            sharedCooldownGroup = "CAMPING",
            reagents = "1x Raw Brilliant Smallfish, 1x Empty Vial (crafts 2)",
            source = "Fishing Trainer (Skill 20). Requires a nearby Campfire.",
            effect = "+8% All Stats to nearby seated players for 1 hr (does not stack with Blessing of Kings).",
        },
        {
            itemID = 279965,
            name = "Fishing Rack",
            reqSkill = 140,
            duration = 3600,
            cooldown = 3600,
            sharedCooldownGroup = "CAMPING",
            reagents = "2x Simple Wood, 1x Crystal Vial, 2x Raw Mithril Head Trout (crafts 2)",
            source = "Blueprint: Fishing Rack (Gelihast in Blackfathom Deeps). Replaces Fish Bowl.",
            effect = "Grants 'Uncommon Fishing' (1 hr, lost on death; Violet Dust does not extend) for Bloated Fish + lures + Fish Bowl stats. Note: Community testing reports 0% bloated fish in ocean waters — use in inland zones.",
        },
        {
            itemID = 279966,
            name = "Fishing Hut",
            reqSkill = 300,
            duration = 3600,
            cooldown = 3600,
            sharedCooldownGroup = "CAMPING",
            reagents = "5x Simple Wood, 2x Bolt of Runecloth, 1x Seasonal Fish Steaks (ID 273295)",
            source = "Blueprint: Fishing Hut (community reports Jammal'an in Sunken Temple). Replaces Fish Bowl.",
            effect = "Unlocks Rare fish catches for 1 hr + provides lures + Fish Bowl stats.",
        },
    },

    -----------------------------------------------------------------------
    -- LEGACY PERKS & COOLDOWNS
    -----------------------------------------------------------------------
    LegacyPerks = {
        {
            name = "Luremaster",
            cooldown = nil,
            effect = "Fishing with an active lure grants up to a 50% chance to catch an extra fish.",
            notes = "Top-priority Forever Legacy perk for gold farming.",
        },
        {
            name = "Working Overtime",
            cooldown = nil,
            effect = "+20% profession skill-up chance.",
            unverified = true,
            notes = "[Community Bug Report] Players report this perk may not consistently trigger on Fishing skill-ups.",
        },
        {
            name = "Dedicated Study",
            cooldown = 82800, -- 23 hours
            effect = "Increases your lowest trade skill by +1.",
            notes = "23-hour cooldown. Tracked on the Cooldowns panel.",
        },
    },

    -----------------------------------------------------------------------
    -- SPECIAL UTILITY, EXTRAVAGANZA & COSMETIC ITEMS
    -----------------------------------------------------------------------
    SpecialItems = {
        { itemID = 19979,  name = "Hook of the Master Angler",   cooldown = 5,    source = "Extravaganza reward (Jang, Booty Bay). Trinket: fish form (swim speed + underwater breathing)." },
        { itemID = 276274, name = "Surfer Shoes",                cooldown = 3600, isForeverNew = true, source = "Extravaganza reward (Jang, Booty Bay). On-use Water Walking for 5m (1h CD, cancelled by damage)." },
        { itemID = 276273, name = "Empty Fish Bucket",           cooldown = nil,  isForeverNew = true, source = "Extravaganza reward (Jang, Booty Bay). Cosmetic off-hand." },
        { itemID = nil,    name = "Master Angler's Fishing Hat", cooldown = nil,  isForeverNew = true, source = "Extravaganza reward (Jang, Booty Bay). Cosmetic helm." },
        { itemID = nil,    name = "Bitter Baitling",             cooldown = nil,  isForeverNew = true, source = "Extravaganza reward (Jang, Booty Bay). Worm companion pet." },
        { itemID = 251525, name = "Savory Whimsyfin Delight",    cooldown = 10,   isForeverNew = true, source = "Cooked from Whimsyfin + Mild Spices (85 Cooking). 60m Orc Pirate/Ninja transform (persists in combat)." },
        { itemID = 273295, name = "Seasonal Fish Steaks",        cooldown = nil,  isForeverNew = true, source = "Cooking reagent made from seasonal fish; required to craft Fishing Hut (Skill 300)." },
    },

    -----------------------------------------------------------------------
    -- ARTISAN FISHING QUEST REFERENCE (Level 35, Skill 225)
    -----------------------------------------------------------------------
    ArtisanQuest = {
        npc = "Nat Pagle (Dustwallow Marsh 58.6, 60.0)",
        fish = {
            { name = "Feralas Ahi",              location = "Verdantis River, Feralas" },
            { name = "Misty Reed Mahi Mahi",     location = "Misty Reed Strand, Swamp of Sorrows" },
            { name = "Sar'theris Striker",       location = "Sar'theris Strand, Desolace" },
            { name = "Savage Coast Blue Sailfin",location = "Savage Coast, Stranglethorn Vale" },
        },
    },
}

-- Fast lookup maps for SkillTracker & Tooltip scanning
NS.PolesByID = {}
for _, p in ipairs(NS.EnhancementsDB.Poles) do
    if p.itemID then NS.PolesByID[p.itemID] = p end
end

NS.LuresByID = {}
NS.LuresByEnchantID = {}
for _, l in ipairs(NS.EnhancementsDB.Lures) do
    if l.itemID then NS.LuresByID[l.itemID] = l end
    if l.enchantID and not NS.LuresByEnchantID[l.enchantID] then
        NS.LuresByEnchantID[l.enchantID] = l
    end
end