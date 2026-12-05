local _, NS = ...

-- Time block keys match WoW's 4 server-time 6-hour windows:
--   b00 = 00:00 - 06:00 | b06 = 06:00 - 12:00
--   b12 = 12:00 - 18:00 | b18 = 18:00 - 00:00
-- Values: "peak", "normal", "low", "none"
local ALL_DAY = { b00 = "normal", b06 = "normal", b12 = "normal", b18 = "normal" }

NS.FishDB = {
    -----------------------------------------------------------------------
    -- SEASONAL & TIME-GATED HIGH-VALUE FISH
    -----------------------------------------------------------------------
    {
        key = "winter_squid",
        itemID = 13755,
        name = "Winter Squid",
        craftID = 13928, -- Grilled Squid
        craftLabel = "Grilled Squid",
        category = "seasonal",
        season = "winter", -- Sep 23 - Mar 20
        timeBlocks = { b00 = "low", b06 = "low", b12 = "peak", b18 = "normal" },
        waterType = "coastal",
        minSkill = 205,
        zones = { "Azshara", "Tanaris", "Feralas", "The Hinterlands", "Swamp of Sorrows", "Eastern Plaguelands", "Blasted Lands" },
        notes = "Winter only (Sep 23 - Mar 20). Peak open-water rate 12:00-18:00 server time. In Forever, Grilled Squid shares the same buff as Hot Smoked Bass and can make Seasonal Fish Steaks.",
    },
    {
        key = "raw_summer_bass",
        itemID = 13756,
        name = "Raw Summer Bass",
        craftID = 13929, -- Hot Smoked Bass
        craftLabel = "Hot Smoked Bass",
        category = "seasonal",
        season = "summer", -- Mar 20 - Sep 23
        timeBlocks = { b00 = "low", b06 = "low", b12 = "peak", b18 = "normal" },
        waterType = "coastal",
        minSkill = 205,
        zones = { "Azshara", "Tanaris", "Feralas", "The Hinterlands", "Swamp of Sorrows", "Eastern Plaguelands", "Blasted Lands" },
        notes = "Summer only (Mar 20 - Sep 23). Peak open-water rate 12:00-18:00 server time. Shares cooked buff with Winter Squid in Forever.",
    },
    {
        key = "raw_nightfin_snapper",
        itemID = 13759,
        name = "Raw Nightfin Snapper",
        craftID = 13931, -- Nightfin Soup
        craftLabel = "Nightfin Soup",
        category = "timegated",
        season = "all",
        timeBlocks = { b00 = "peak", b06 = "low", b12 = "none", b18 = "low" },
        waterType = "inland",
        minSkill = 205,
        zones = { "Moonglade", "Feralas", "Felwood", "Western Plaguelands", "Winterspring", "Un'Goro Crater" },
        notes = "0% catch rate from 12:00-18:00 server time. Highest open-water catch rate from 00:00-06:00 (Moonglade & Feralas rivers are top spots).",
    },
    {
        key = "raw_sunscale_salmon",
        itemID = 13760,
        name = "Raw Sunscale Salmon",
        craftID = 13932, -- Poached Sunscale Salmon
        craftLabel = "Poached Sunscale Salmon",
        category = "timegated",
        season = "all",
        timeBlocks = { b00 = "none", b06 = "low", b12 = "peak", b18 = "low" },
        waterType = "inland",
        minSkill = 205,
        zones = { "Moonglade", "Feralas", "Felwood", "Western Plaguelands", "Winterspring", "Un'Goro Crater" },
        notes = "0% catch rate from 00:00-06:00 server time. Peaks 12:00-18:00. Forever note: cooking Poached Sunscale Salmon (240+) requires an Iron Oven.",
    },
    {
        key = "stonescale_eel",
        itemID = 13422,
        name = "Stonescale Eel",
        craftID = 13423, -- Stonescale Oil
        craftLabel = "Stonescale Oil",
        category = "economy",
        season = "all",
        timeBlocks = { b00 = "peak", b06 = "peak", b12 = "low", b18 = "low" },
        waterType = "coastal",
        minSkill = 205,
        zones = { "Tanaris", "Azshara", "Feralas", "Stranglethorn Vale", "Riverglades" },
        notes = "Open-water rate spikes (~15-20%) from 00:00-12:00 vs ~2% from 12:00-00:00. Stonescale Eel Swarms spawn 24/7.",
    },

    -----------------------------------------------------------------------
    -- FOREVER EXCLUSIVE & SPECIALTY FISH
    -----------------------------------------------------------------------
    {
        key = "whimsyfin",
        itemID = nil, -- Auto-discovered at runtime by exact name
        name = "Whimsyfin",
        craftID = 251525, -- Savory Whimsyfin Delight
        craftLabel = "Savory Whimsyfin Delight",
        category = "special",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 55,
        zones = { "Redridge Mountains" },
        notes = "WoW: Forever exclusive! Caught from School of Whimsyfin pools in Redridge Mountains. Cooks with Mild Spices (85 Cooking) into a 60m Orc Pirate/Ninja transform.",
    },
    {
        key = "deviate_fish",
        itemID = 6522,
        name = "Deviate Fish",
        craftID = 6657, -- Savory Deviate Delight
        craftLabel = "Savory Deviate Delight",
        category = "special",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 55,
        zones = { "The Barrens", "Wailing Caverns" },
        notes = "Barrens oasis pools and instanced Wailing Caverns (PvP-safe). Cooks into Savory Deviate Delight.",
    },
    {
        key = "speckled_tastyfish",
        itemID = 19807,
        name = "Speckled Tastyfish",
        craftID = nil,
        category = "special",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 130,
        zones = { "Stranglethorn Vale" },
        notes = "Stranglethorn Fishing Extravaganza only (Sundays 14:00-16:00 server time). Turn in 40 to Riggle Bassbait; up to 250 winners per ruleset in Forever.",
    },
    {
        key = "zulian_mudskunk",
        itemID = 19975,
        name = "Zulian Mudskunk",
        craftID = nil,
        category = "special",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 330,
        zones = { "Zul'Gurub" },
        notes = "Caught from Muddy Churning Waters inside Zul'Gurub. Combine 5 with Nat Pagle's Mudskunk Lure to summon Gahz'ranka.",
    },

    -----------------------------------------------------------------------
    -- ALCHEMY & HIGH-DEMAND ECONOMY FISH
    -----------------------------------------------------------------------
    {
        key = "oily_blackmouth",
        itemID = 6358,
        name = "Oily Blackmouth",
        craftID = 6370, -- Blackmouth Oil
        craftLabel = "Blackmouth Oil",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 55,
        zones = { "Westfall", "Darkshore", "The Barrens", "Silverpine Forest", "Wetlands", "Hillsbrad Foothills", "Stranglethorn Vale" },
        notes = "Key Alchemy reagent (Free Action Potion, Enchant Gloves - Fishing). Best farmed from Oily Blackmouth Schools.",
    },
    {
        key = "firefin_snapper",
        itemID = 6359,
        name = "Firefin Snapper",
        craftID = 6371, -- Fire Oil
        craftLabel = "Fire Oil",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Dustwallow Marsh", "Desolace", "Tanaris", "Feralas", "Swamp of Sorrows" },
        notes = "Pressed into Fire Oil (Elixir of Firepower / Greater Firepower). Schools spawn heavily along STV and Tanaris coasts.",
    },
    {
        key = "raw_sagefish",
        itemID = 21071,
        name = "Raw Sagefish",
        craftID = 21072, -- Smoked Sagefish
        craftLabel = "Smoked Sagefish",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 55,
        zones = { "Hillsbrad Foothills", "Silverpine Forest", "Alterac Mountains", "Arathi Highlands", "Duskwood", "Wetlands" },
        notes = "Caught from Sagefish Schools. Cooks into MP5 caster food.",
    },
    {
        key = "raw_greater_sagefish",
        itemID = 21153,
        name = "Raw Greater Sagefish",
        craftID = 21217, -- Sagefish Delight
        craftLabel = "Sagefish Delight",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Alterac Mountains", "Arathi Highlands", "The Hinterlands", "Feralas" },
        notes = "Caught from Greater Sagefish Schools. Cooks into high-tier MP5 food.",
    },
    {
        key = "raw_glossy_mightfish",
        itemID = 13754,
        name = "Raw Glossy Mightfish",
        craftID = 13927, -- Cooked Glossy Mightfish
        craftLabel = "Cooked Glossy Mightfish",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 205,
        zones = { "Tanaris", "Azshara", "Feralas", "The Hinterlands", "Swamp of Sorrows", "Riverglades" },
        notes = "Steady coastal catch alongside Winter Squid / Summer Bass.",
    },
    {
        key = "large_raw_mightfish",
        itemID = 13893,
        name = "Large Raw Mightfish",
        craftID = 13934, -- Mightfish Steak
        craftLabel = "Mightfish Steak",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 330,
        zones = { "Azshara", "Eastern Plaguelands", "Winterspring" },
        notes = "High-skill coastal catch (Bay of Storms). Cooks into Stamina raid food.",
    },
    {
        key = "darkclaw_lobster",
        itemID = 13888,
        name = "Darkclaw Lobster",
        craftID = 13933, -- Lobster Stew
        craftLabel = "Lobster Stew",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 330,
        zones = { "Azshara" },
        notes = "Bay of Storms open water (330+ min / 425 no-miss). Also used in endgame Cooking feasts.",
    },
    {
        key = "raw_whitescale_salmon",
        itemID = 13889,
        name = "Raw Whitescale Salmon",
        craftID = 13935, -- Baked Salmon
        craftLabel = "Baked Salmon",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 205,
        zones = { "Winterspring", "Eastern Plaguelands", "Western Plaguelands", "Un'Goro Crater", "Felwood" },
        notes = "High-level inland waters; great Cooking skill-up to 300.",
    },
    {
        key = "raw_spotted_yellowtail",
        itemID = 4603,
        name = "Raw Spotted Yellowtail",
        craftID = 6887, -- Spotted Yellowtail
        craftLabel = "Spotted Yellowtail",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 205,
        zones = { "Tanaris", "Feralas", "Azshara", "The Hinterlands", "Stranglethorn Vale", "Riverglades" },
        notes = "High catch rate in Tanaris/Feralas; can be cooked on a basic campfire for easy 225-275 Cooking.",
    },
    {
        key = "raw_mithril_head_trout",
        itemID = 8365,
        name = "Raw Mithril Head Trout",
        craftID = 8364, -- Mithril Head Trout
        craftLabel = "Mithril Head Trout",
        category = "economy",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Arathi Highlands", "Alterac Mountains", "Dustwallow Marsh", "Desolace", "Swamp of Sorrows" },
        notes = "Forever crafting reagent: 2x Raw Mithril Head Trout required to craft a Fishing Rack (Skill 140).",
    },

    -----------------------------------------------------------------------
    -- FOREVER FISHING-BUFF FOOD FISH (+Fishing & +5% Kill XP when cooked)
    -----------------------------------------------------------------------
    {
        key = "raw_loch_frenzy",
        itemID = 6317,
        name = "Raw Loch Frenzy",
        craftID = 6316, -- Loch Frenzy Delight (+3 Fishing, 15m)
        craftLabel = "Loch Frenzy Delight (+3 Fish)",
        category = "buff_food",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 55,
        zones = { "Loch Modan" },
        notes = "Cooks into Loch Frenzy Delight (+3 Fishing & +5% kill XP for 15 min in Forever).",
    },
    {
        key = "raw_bristle_whisker_catfish",
        itemID = 6308,
        name = "Raw Bristle Whisker Catfish",
        craftID = 4593, -- Bristle Whisker Catfish (+8 Fishing, 15m)
        craftLabel = "Bristle Whisker Catfish (+8 Fish)",
        category = "buff_food",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 55,
        zones = { "Redridge Mountains", "Hillsbrad Foothills", "Ashenvale", "Wetlands", "Duskwood", "Loch Modan", "The Barrens" },
        notes = "Cooks into Bristle Whisker Catfish (+8 Fishing & +5% kill XP for 15 min in Forever).",
    },
    {
        key = "raw_rockscale_cod",
        itemID = 6362,
        name = "Raw Rockscale Cod",
        craftID = 4594, -- Rockscale Cod (+12 Fishing, 15m)
        craftLabel = "Rockscale Cod (+12 Fish)",
        category = "buff_food",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Dustwallow Marsh", "Desolace", "Swamp of Sorrows", "Arathi Highlands", "Hillsbrad Foothills" },
        notes = "Cooks into Rockscale Cod (+12 Fishing & +5% kill XP for 15 min in Forever).",
    },
    {
        key = "raw_redgill",
        itemID = 13758,
        name = "Raw Redgill",
        craftID = 13930, -- Filet of Redgill (+18 Fishing, 15m)
        craftLabel = "Filet of Redgill (+18 Fish)",
        category = "buff_food",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 205,
        zones = { "Feralas", "The Hinterlands", "Moonglade", "Western Plaguelands", "Un'Goro Crater", "Felwood" },
        notes = "Cooks into Filet of Redgill (+18 Fishing & +5% kill XP for 15 min in Forever). Easy campfire craft.",
    },
    {
        key = "raw_spinefin_halibut",
        itemID = 8959,
        name = "Raw Spinefin Halibut",
        craftID = 8957, -- Spinefin Halibut (+18 Fishing, 15m)
        craftLabel = "Spinefin Halibut (+18 Fish)",
        category = "buff_food",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 205,
        zones = { "Tanaris", "Feralas", "Azshara", "The Hinterlands", "Riverglades" },
        notes = "Cooks into Spinefin Halibut (+18 Fishing & +5% kill XP for 15 min in Forever).",
    },

    -----------------------------------------------------------------------
    -- STARTER / LEVELING FISH
    -----------------------------------------------------------------------
    {
        key = "raw_brilliant_smallfish",
        itemID = 6291,
        name = "Raw Brilliant Smallfish",
        craftID = 6290, -- Brilliant Smallfish
        craftLabel = "Brilliant Smallfish",
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "both",
        minSkill = 1,
        zones = { "Elwynn Forest", "Dun Morogh", "Teldrassil", "Durotar", "Mulgore", "Tirisfal Glades", "Zephras Isle", "Stormwind City", "Orgrimmar" },
        notes = "Forever crafting reagent: 1x Raw Brilliant Smallfish + Empty Vial crafts a Fish Bowl (Skill 20).",
    },
    {
        key = "raw_slitherskin_mackerel",
        itemID = 6303,
        name = "Raw Slitherskin Mackerel",
        craftID = 787, -- Slitherskin Mackerel
        craftLabel = "Slitherskin Mackerel",
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 1,
        zones = { "Durotar", "Teldrassil", "Tirisfal Glades", "Westfall", "Darkshore", "Zephras Isle" },
        notes = "Common starter coastal fish.",
    },
    {
        key = "raw_longjaw_mud_snapper",
        itemID = 6289,
        name = "Raw Longjaw Mud Snapper",
        craftID = 4592, -- Longjaw Mud Snapper
        craftLabel = "Longjaw Mud Snapper",
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 1,
        zones = { "Stormwind City", "Ironforge", "Orgrimmar", "Thunder Bluff", "Elwynn Forest", "Loch Modan", "Westfall", "The Barrens" },
        notes = "Very common in capital cities and 1-150 inland zones.",
    },
    {
        key = "raw_rainbow_fin_albacore",
        itemID = 6361,
        name = "Raw Rainbow Fin Albacore",
        craftID = 5095, -- Rainbow Fin Albacore
        craftLabel = "Rainbow Fin Albacore",
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 55,
        zones = { "Westfall", "Darkshore", "Wetlands", "The Barrens", "Silverpine Forest", "Hillsbrad Foothills" },
        notes = "Mid-early coastal leveling fish.",
    },
    {
        key = "lightning_eel",
        itemID = 13757,
        name = "Lightning Eel",
        craftID = nil,
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 205,
        zones = { "Tanaris", "Azshara", "Feralas", "The Hinterlands" },
        notes = "Coastal bycatch while fishing Squid/Bass/Mightfish.",
    },
    {
        key = "sickly_looking_fish",
        itemID = 6299,
        name = "Sickly Looking Fish",
        craftID = nil,
        category = "leveling",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 1,
        zones = { "Undercity" },
        notes = "Unique trash/novelty catch from Undercity canals.",
    },

    -----------------------------------------------------------------------
    -- CONTAINERS, POOLS & ELEMENTAL WATER
    -----------------------------------------------------------------------
    {
        key = "mithril_bound_trunk",
        itemID = 21228,
        name = "Mithril Bound Trunk",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 205,
        zones = { "Tanaris", "Azshara", "Feralas", "Stranglethorn Vale", "Riverglades" },
        notes = "Fished from Floating Wreckage and high-level pools (Bolt of Runecloth, Rugged Leather, potions, greens). Late-Nov community reports note lower item count per trunk than launch.",
    },
    {
        key = "iron_bound_trunk",
        itemID = 21150,
        name = "Iron Bound Trunk",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Desolace", "Dustwallow Marsh", "Swamp of Sorrows", "Wetlands" },
        notes = "Mid-level Floating Wreckage / pool chest (Silk/Mageweave, Heavy/Thick Leather, consumables).",
    },
    {
        key = "essence_of_water",
        itemID = 7080,
        name = "Essence of Water",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 330,
        zones = { "Azshara" },
        notes = "Fished from Pools of Elemental Water in Azshara (Bay of Storms). Requires 330+ to cast / 425 for zero misses.",
    },
    {
        key = "globe_of_water",
        itemID = 7079,
        name = "Globe of Water",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "pool",
        minSkill = 330,
        zones = { "Azshara" },
        notes = "Common drop alongside Essence of Water from Azshara Elemental Water pools.",
    },
    {
        key = "bloated_oily_blackmouth",
        itemID = 21162,
        name = "Bloated Oily Blackmouth",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 55,
        zones = { "Westfall", "Darkshore", "The Barrens", "Wetlands", "Stranglethorn Vale" },
        notes = "Container fish boosted by Fishing Rack (Uncommon) / Fishing Hut (Rare) camp buffs.",
    },
    {
        key = "bloated_rockscale_cod",
        itemID = 21164,
        name = "Bloated Rockscale Cod",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "coastal",
        minSkill = 130,
        zones = { "Stranglethorn Vale", "Dustwallow Marsh", "Desolace", "Swamp of Sorrows" },
        notes = "Container fish boosted by Fishing Rack / Fishing Hut camp buffs.",
    },
    {
        key = "bloated_redgill",
        itemID = 13881,
        name = "Bloated Redgill",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 205,
        zones = { "Feralas", "Moonglade", "The Hinterlands", "Western Plaguelands" },
        notes = "Container fish boosted by Fishing Rack / Fishing Hut camp buffs.",
    },
    {
        key = "bloated_salmon",
        itemID = 13891,
        name = "Bloated Salmon",
        craftID = nil,
        category = "container",
        season = "all",
        timeBlocks = ALL_DAY,
        waterType = "inland",
        minSkill = 205,
        zones = { "Winterspring", "Eastern Plaguelands", "Felwood", "Un'Goro Crater" },
        notes = "Container fish boosted by Fishing Rack / Fishing Hut camp buffs.",
    },
}

-- Build fast lookup indexes at load time
NS.FishByKey = {}
NS.FishByID = {}
NS.FishByName = {}

for _, fish in ipairs(NS.FishDB) do
    NS.FishByKey[fish.key] = fish
    if fish.itemID then
        NS.FishByID[fish.itemID] = fish
    end
    NS.FishByName[fish.name] = fish
end