local _, NS = ...

-- Keyed by exact GetZoneText() / C_Map zone name
NS.ZonesDB = {
    -----------------------------------------------------------------------
    -- TIER 1: STARTER ZONES (Min 1 / No-Miss 25)
    -----------------------------------------------------------------------
    ["Zephras Isle"] = {
        minSkill = 1, noMissSkill = 25, faction = "Neutral (Phased)", levelRange = "1-12",
        isForeverNew = true,
        waterTypes = { "coastal", "inland" },
        fish = { "raw_brilliant_smallfish", "raw_slitherskin_mackerel" },
        pools = {},
        trainers = { "Fenn Fairweather (Neutral)", "Baelann Swiftcurrent (Neutral)" },
        notes = "New WoW: Forever Skyborne starting island. Safe 1-75 leveling waters with two neutral fishing trainers.",
    },
    ["Elwynn Forest"] = {
        minSkill = 1, noMissSkill = 25, faction = "Alliance", levelRange = "1-10",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Lee Brown (Crystal Lake, Goldshire — also sells Bottles & Baubles)" },
        notes = "Fast Alliance 1-75 leveling. Lee Brown's Bottles and Baubles can yield Shiny Silver Coins (+30 Fishing).",
    },
    ["Dun Morogh"] = {
        minSkill = 1, noMissSkill = 25, faction = "Alliance", levelRange = "1-10",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Paxton Ganter (Kharanos)" },
    },
    ["Teldrassil"] = {
        minSkill = 1, noMissSkill = 25, faction = "Alliance", levelRange = "1-10",
        waterTypes = { "inland", "coastal" },
        fish = { "raw_brilliant_smallfish", "raw_slitherskin_mackerel" },
        pools = {},
        trainers = { "Androl Oakhand (Rut'theran Village)" },
    },
    ["Durotar"] = {
        minSkill = 1, noMissSkill = 25, faction = "Horde", levelRange = "1-10",
        waterTypes = { "coastal", "inland" },
        fish = { "raw_brilliant_smallfish", "raw_slitherskin_mackerel" },
        pools = {},
        trainers = { "Lau'Tiki (Sen'jin Village)" },
    },
    ["Mulgore"] = {
        minSkill = 1, noMissSkill = 25, faction = "Horde", levelRange = "1-10",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Uthan Stillwater (Bloodhoof Village)" },
    },
    ["Tirisfal Glades"] = {
        minSkill = 1, noMissSkill = 25, faction = "Horde", levelRange = "1-10",
        waterTypes = { "inland", "coastal" },
        fish = { "raw_brilliant_smallfish", "raw_slitherskin_mackerel" },
        pools = {},
        trainers = { "Clyde Kellen (Brill)" },
    },

    -----------------------------------------------------------------------
    -- TIER 2: CAPITAL CITIES (Min 1 / No-Miss 75)
    -----------------------------------------------------------------------
    ["Stormwind City"] = {
        minSkill = 1, noMissSkill = 75, faction = "Alliance", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Arnold Leland (Canals 45.7, 58.4)" },
        notes = "Safe 1-130 leveling right beside Catherine Leland (recipes & lures).",
    },
    ["Ironforge"] = {
        minSkill = 1, noMissSkill = 75, faction = "Alliance", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Grimnur Stonebrand (Forlorn Cavern)" },
    },
    ["Darnassus"] = {
        minSkill = 1, noMissSkill = 75, faction = "Alliance", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Astaia (Temple Gardens)" },
    },
    ["Orgrimmar"] = {
        minSkill = 1, noMissSkill = 75, faction = "Horde", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Lumak (Valley of Honor 69.8, 29.7)" },
    },
    ["Thunder Bluff"] = {
        minSkill = 1, noMissSkill = 75, faction = "Horde", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "raw_brilliant_smallfish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Kah Mistrunner (Lower Rise)" },
    },
    ["Undercity"] = {
        minSkill = 1, noMissSkill = 75, faction = "Horde", levelRange = "City",
        waterTypes = { "inland" },
        fish = { "sickly_looking_fish", "raw_longjaw_mud_snapper" },
        pools = {},
        trainers = { "Armand Cromwell (Magic Quarter)" },
    },

    -----------------------------------------------------------------------
    -- TIER 3: EARLY CONTESTED / 10-25 ZONES (Min 55 / No-Miss 150)
    -----------------------------------------------------------------------
    ["Redridge Mountains"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "15-25",
        waterTypes = { "inland", "pool" },
        fish = { "whimsyfin", "raw_bristle_whisker_catfish", "raw_longjaw_mud_snapper" },
        pools = { "School of Whimsyfin" },
        trainers = { "Matthew Hooper (Lakeshire)" },
        notes = "WoW: Forever exclusive home of School of Whimsyfin pools around Lake Everstill & rivers.",
    },
    ["Westfall"] = {
        minSkill = 55, noMissSkill = 150, faction = "Alliance", levelRange = "10-20",
        waterTypes = { "coastal" },
        fish = { "oily_blackmouth", "raw_rainbow_fin_albacore", "bloated_oily_blackmouth" },
        pools = { "Oily Blackmouth School", "Floating Debris" },
    },
    ["Darkshore"] = {
        minSkill = 55, noMissSkill = 150, faction = "Alliance", levelRange = "10-20",
        waterTypes = { "coastal", "inland" },
        fish = { "oily_blackmouth", "raw_rainbow_fin_albacore", "raw_bristle_whisker_catfish" },
        pools = { "Oily Blackmouth School", "Floating Debris" },
        notes = "Quest 'The Family and the Fishing Pole' rewards Blump Family Fishing Pole (+3 Fishing).",
    },
    ["Loch Modan"] = {
        minSkill = 55, noMissSkill = 150, faction = "Alliance", levelRange = "10-20",
        waterTypes = { "inland" },
        fish = { "raw_loch_frenzy", "raw_bristle_whisker_catfish", "raw_longjaw_mud_snapper" },
        pools = {},
        notes = "Best source of Raw Loch Frenzy (Loch Frenzy Delight: +3 Fishing & +5% XP).",
    },
    ["The Barrens"] = {
        minSkill = 55, noMissSkill = 150, faction = "Horde", levelRange = "10-25",
        waterTypes = { "inland", "coastal", "pool" },
        fish = { "deviate_fish", "oily_blackmouth", "raw_bristle_whisker_catfish" },
        pools = { "School of Deviate Fish", "Oily Blackmouth School" },
        notes = "Oases (Lushwater, Stagnant, Forgotten Pools) spawn Deviate Fish; Ratchet coast spawns Oily Blackmouth.",
    },
    ["Silverpine Forest"] = {
        minSkill = 55, noMissSkill = 150, faction = "Horde", levelRange = "10-20",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "oily_blackmouth", "raw_sagefish", "raw_rainbow_fin_albacore" },
        pools = { "Oily Blackmouth School", "Sagefish School" },
    },
    ["Wetlands"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "20-30",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "oily_blackmouth", "raw_sagefish", "raw_bristle_whisker_catfish", "iron_bound_trunk" },
        pools = { "Oily Blackmouth School", "Sagefish School", "Floating Wreckage" },
    },
    ["Hillsbrad Foothills"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "20-30",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "oily_blackmouth", "raw_sagefish", "raw_bristle_whisker_catfish", "raw_rockscale_cod" },
        pools = { "Oily Blackmouth School", "Sagefish School" },
    },
    ["Ashenvale"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "18-30",
        waterTypes = { "inland", "coastal" },
        fish = { "raw_bristle_whisker_catfish", "oily_blackmouth" },
        pools = { "Oily Blackmouth School" },
        notes = "Mystral Lake is a popular quiet 130-205 leveling spot.",
    },
    ["Stonetalon Mountains"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "15-27",
        waterTypes = { "inland" },
        fish = { "raw_bristle_whisker_catfish", "raw_mithril_head_trout" },
        pools = {},
    },
    ["Duskwood"] = {
        minSkill = 55, noMissSkill = 150, faction = "Contested", levelRange = "18-30",
        waterTypes = { "inland", "pool" },
        fish = { "raw_sagefish", "raw_bristle_whisker_catfish" },
        pools = { "Sagefish School" },
        notes = "Rotted One undead mobs in Duskwood drop Flesh Eating Worm (+75 lure).",
    },

    -----------------------------------------------------------------------
    -- TIER 4: MID-LEVEL ZONES (Min 130 / No-Miss 225)
    -----------------------------------------------------------------------
    ["Stranglethorn Vale"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "30-45",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "firefin_snapper", "oily_blackmouth", "stonescale_eel", "raw_rockscale_cod", "raw_greater_sagefish", "speckled_tastyfish", "mithril_bound_trunk", "iron_bound_trunk" },
        pools = { "School of Tastyfish (Sun 14-16)", "Firefin Snapper School", "Stonescale Eel Swarm", "Greater Sagefish School", "Floating Wreckage" },
        trainers = { "Old Man Heming (Booty Bay 27.4, 77.0 — Expert book 1g)", "Jang (Booty Bay 26.7, 76.4 — Extravaganza rewards)" },
        notes = "Hosts the Stranglethorn Fishing Extravaganza (Sundays 14:00-16:00). Savage Coast drops Savage Coast Blue Sailfin for Artisan quest. Jaguero Isle water is 205/300!",
    },
    ["Dustwallow Marsh"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "35-45",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "firefin_snapper", "raw_rockscale_cod", "raw_mithril_head_trout", "iron_bound_trunk" },
        pools = { "Firefin Snapper School", "Floating Wreckage" },
        trainers = { "Nat Pagle (58.6, 60.0 — Artisan Fishing quest at Skill 225 / Lvl 35)" },
        hazards = "Lord Angler (Lvl 44 Rare) patrols near Nat Pagle's Isle — drops Ravaged Fishing Pole (+15 Fishing)!",
        notes = "Ideal 150-225 leveling spot right beside Nat Pagle.",
    },
    ["Desolace"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "30-40",
        waterTypes = { "coastal", "pool" },
        fish = { "firefin_snapper", "raw_rockscale_cod", "raw_mithril_head_trout", "iron_bound_trunk" },
        pools = { "Firefin Snapper School", "Floating Wreckage" },
        notes = "Sar'theris Strand drops Sar'theris Striker (Artisan quest). Underwater Shellfish Traps off SW coast have ~1% chance for Big Iron Fishing Pole (+20).",
    },
    ["Swamp of Sorrows"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "35-45",
        waterTypes = { "coastal", "inland" },
        fish = { "winter_squid", "raw_summer_bass", "raw_rockscale_cod", "raw_mithril_head_trout", "raw_glossy_mightfish" },
        pools = { "Firefin Snapper School" },
        notes = "Misty Reed Strand (east coast) drops Misty Reed Mahi Mahi (Artisan quest) and seasonal Squid/Bass.",
    },
    ["Arathi Highlands"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "30-40",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "raw_greater_sagefish", "raw_mithril_head_trout", "raw_rockscale_cod" },
        pools = { "Greater Sagefish School", "Oily Blackmouth School" },
    },
    ["Alterac Mountains"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "30-40",
        waterTypes = { "inland", "pool" },
        fish = { "raw_greater_sagefish", "raw_mithril_head_trout" },
        pools = { "Greater Sagefish School" },
    },
    ["Thousand Needles"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "25-35",
        waterTypes = { "inland" },
        fish = { "raw_mithril_head_trout", "raw_bristle_whisker_catfish" },
        pools = {},
    },
    ["Badlands"] = {
        minSkill = 130, noMissSkill = 225, faction = "Contested", levelRange = "35-45",
        waterTypes = { "inland" },
        fish = { "raw_mithril_head_trout" },
        pools = {},
    },

    -----------------------------------------------------------------------
    -- TIER 5: HIGH-LEVEL ZONES (Min 205 / No-Miss 300)
    -----------------------------------------------------------------------
    ["Riverglades"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "35-45",
        isForeverNew = true,
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "mithril_bound_trunk", "stonescale_eel", "raw_spotted_yellowtail", "raw_glossy_mightfish", "raw_spinefin_halibut" },
        pools = { "Floating Wreckage", "Stonescale Eel Swarm" },
        trainers = { "Krix (Powderfuse Port 79.2, 54.6 — Neutral trainer)" },
        hazards = "Lvl 49 Elite mob patrols the coastline — stay alert while farming Floating Wreckage!",
        notes = "New WoW: Forever zone east of Badlands/Redridge. Quieter alternative to Tanaris for Mithril Bound Trunks, Stonescale Eels, and Goblin adventure chests.",
    },
    ["Tanaris"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "40-50",
        waterTypes = { "coastal", "pool" },
        fish = { "winter_squid", "raw_summer_bass", "stonescale_eel", "raw_glossy_mightfish", "raw_spotted_yellowtail", "raw_spinefin_halibut", "firefin_snapper", "mithril_bound_trunk" },
        pools = { "Floating Wreckage", "Stonescale Eel Swarm", "Firefin Snapper School" },
        notes = "Premier coastal gold-farming loop (Steamwheedle Port -> Lost Rigger Cove -> Land's End Beach).",
    },
    ["Feralas"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "40-50",
        waterTypes = { "inland", "coastal", "pool" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_redgill", "winter_squid", "raw_summer_bass", "stonescale_eel", "raw_glossy_mightfish", "mithril_bound_trunk" },
        pools = { "Stonescale Eel Swarm", "Greater Sagefish School", "Floating Wreckage" },
        notes = "Verdantis River drops Feralas Ahi (Artisan quest). Inland rivers yield Nightfin/Sunscale/Redgill; Sardor/Feathermoon coast yields Squid/Bass/Eels.",
    },
    ["Moonglade"] = {
        minSkill = 205, noMissSkill = 300, faction = "Sanctuary", levelRange = "Safe",
        waterTypes = { "inland" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_redgill", "bloated_redgill" },
        pools = {},
        notes = "Sanctuary zone (zero PvP). Lake Elune'ara is the #1 relaxed spot for Nightfin Snapper (00:00-06:00) and Sunscale Salmon (12:00-18:00).",
    },
    ["The Hinterlands"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "45-50",
        waterTypes = { "coastal", "inland", "pool" },
        fish = { "winter_squid", "raw_summer_bass", "raw_redgill", "raw_greater_sagefish", "raw_spotted_yellowtail", "raw_glossy_mightfish" },
        pools = { "Greater Sagefish School", "Floating Wreckage" },
        notes = "Horde quest 'Snapjaws, Mon!' (Revantusk Village) rewards Nat Pagle's Extreme Angler FC-5000 (+25 Fishing).",
    },
    ["Felwood"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "48-55",
        waterTypes = { "inland" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_whitescale_salmon", "raw_redgill" },
        pools = {},
    },
    ["Un'Goro Crater"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "48-55",
        waterTypes = { "inland" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_whitescale_salmon", "raw_redgill" },
        pools = {},
    },
    ["Western Plaguelands"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "51-58",
        waterTypes = { "inland" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_whitescale_salmon", "raw_redgill" },
        pools = {},
    },
    ["Azshara"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "45-55",
        waterTypes = { "coastal", "pool" },
        fish = { "winter_squid", "raw_summer_bass", "stonescale_eel", "raw_glossy_mightfish", "mithril_bound_trunk", "essence_of_water", "darkclaw_lobster", "large_raw_mightfish" },
        pools = { "Pool of Elemental Water (Bay of Storms)", "Stonescale Eel Swarm", "Floating Wreckage" },
        notes = "Outer coast is 205/300; Bay of Storms inner ocean jumps to 330/425 (requires pole + lure/food/coin).",
    },
    ["Blasted Lands"] = {
        minSkill = 205, noMissSkill = 300, faction = "Contested", levelRange = "45-55",
        waterTypes = { "coastal" },
        fish = { "winter_squid", "raw_summer_bass", "raw_glossy_mightfish" },
        pools = {},
    },

    -----------------------------------------------------------------------
    -- TIER 6: ENDGAME 330 / 425 ZONES (Requires Buffs/Gear Past 300!)
    -----------------------------------------------------------------------
    ["Winterspring"] = {
        minSkill = 330, noMissSkill = 425, faction = "Contested", levelRange = "53-60",
        waterTypes = { "inland" },
        fish = { "raw_nightfin_snapper", "raw_sunscale_salmon", "raw_whitescale_salmon", "bloated_salmon" },
        pools = {},
        notes = "Requires 330+ effective skill to cast and 425 for zero escapes.",
    },
    ["Eastern Plaguelands"] = {
        minSkill = 330, noMissSkill = 425, faction = "Contested", levelRange = "53-60",
        waterTypes = { "inland", "coastal" },
        fish = { "raw_whitescale_salmon", "winter_squid", "raw_summer_bass", "large_raw_mightfish", "bloated_salmon" },
        pools = {},
        notes = "Requires 330+ to cast / 425 no-miss.",
    },
    ["Burning Steppes"] = {
        minSkill = 330, noMissSkill = 425, faction = "Contested", levelRange = "50-58",
        waterTypes = { "inland" },
        fish = { "raw_whitescale_salmon", "raw_redgill" },
        pools = {},
    },
    ["Deadwind Pass"] = {
        minSkill = 330, noMissSkill = 425, faction = "Contested", levelRange = "55-60",
        waterTypes = { "inland" },
        fish = { "raw_whitescale_salmon", "raw_nightfin_snapper", "raw_sunscale_salmon" },
        pools = {},
        notes = "Secluded 330/425 waters with almost zero player traffic.",
    },

    -----------------------------------------------------------------------
    -- INSTANCED DUNGEON / RAID FISHING ZONES
    -----------------------------------------------------------------------
    ["Wailing Caverns"] = {
        minSkill = 55, noMissSkill = 150, faction = "Instance", levelRange = "17-24",
        waterTypes = { "inland" },
        fish = { "deviate_fish" },
        pools = {},
        notes = "Completely PvP-safe Deviate Fish farming inside the entrance cavern.",
    },
    ["Blackfathom Deeps"] = {
        minSkill = 55, noMissSkill = 150, faction = "Instance", levelRange = "20-30",
        waterTypes = { "inland" },
        fish = { "raw_bristle_whisker_catfish", "oily_blackmouth" },
        pools = {},
        notes = "Safe indoor water; Gelihast inside BFD drops Blueprint: Fishing Rack (Skill 140).",
    },
    ["Maraudon"] = {
        minSkill = 205, noMissSkill = 300, faction = "Instance", levelRange = "46-55",
        waterTypes = { "inland" },
        fish = { "raw_redgill", "raw_nightfin_snapper", "raw_sunscale_salmon" },
        pools = {},
        notes = "Safe instanced 205/300 water inside the Earth Song Falls wing.",
    },
    ["Zul'Gurub"] = {
        minSkill = 330, noMissSkill = 425, faction = "Raid", levelRange = "60",
        waterTypes = { "pool", "inland" },
        fish = { "zulian_mudskunk" },
        pools = { "Muddy Churning Waters" },
        notes = "Pagles' Pointe: fish Zulian Mudskunk and use Mudskunk Lure (requires 330+ / 425) to summon Gahz'ranka.",
    },
}

-- Subzone overrides (checked before parent zone via GetSubZoneText())
NS.SubzoneOverrides = {
    ["Bay of Storms"] = {
        parentZone = "Azshara",
        minSkill = 330,
        noMissSkill = 425,
        fish = { "essence_of_water", "globe_of_water", "darkclaw_lobster", "large_raw_mightfish", "winter_squid", "raw_summer_bass", "stonescale_eel" },
        pools = { "Pool of Elemental Water", "Stonescale Eel Swarm", "Floating Wreckage" },
        notes = "Bay of Storms jumps to 330 min / 425 no-miss! Top spot for Elemental Water pools and Darkclaw Lobster.",
    },
    ["Jaguero Isle"] = {
        parentZone = "Stranglethorn Vale",
        minSkill = 205,
        noMissSkill = 300,
        fish = { "stonescale_eel", "raw_spotted_yellowtail", "mithril_bound_trunk", "firefin_snapper" },
        pools = { "Stonescale Eel Swarm", "Floating Wreckage" },
        notes = "Island SE of Booty Bay uses 205/300 water instead of STV's normal 130/225 bracket.",
    },
}

-- Curated Hidden, New Forever, and Niche Fishing Locations for the UI browser
NS.HiddenSpots = {
    {
        name = "Riverglades Coast & Wreckage Loop",
        zone = "Riverglades",
        coords = "Eastwind Shore / Powderfuse Port (79.2, 54.6)",
        skillReq = "205 / 300",
        tag = "WoW: Forever New",
        details = "Quieter alternative to Tanaris for Floating Wreckage (Mithril Bound Trunks), Stonescale Eels, and Goblin adventure chests. Watch out for the Lvl 49 Elite patrolling the coast!",
    },
    {
        name = "Lake Everstill — Whimsyfin Pools",
        zone = "Redridge Mountains",
        coords = "Lake Everstill & eastern rivers",
        skillReq = "55 / 150",
        tag = "WoW: Forever Exclusive",
        details = "Only known spawn for School of Whimsyfin. Cook with Mild Spices (85 Cooking) for Savory Whimsyfin Delight (60m Orc Pirate/Ninja combat transform).",
    },
    {
        name = "Nat Pagle's Isle — Lord Angler Rare",
        zone = "Dustwallow Marsh",
        coords = "58.6, 60.0 (surrounding islets)",
        skillReq = "130 / 225",
        tag = "Rare Pole Drop",
        details = "Lord Angler (Lvl 44 rare) patrols near Nat Pagle and drops the Ravaged Fishing Pole (+15 Fishing, Skill 50, Lvl 20).",
    },
    {
        name = "Bay of Storms — Elemental Water",
        zone = "Azshara",
        coords = "Bay of Storms inner islands & coast",
        skillReq = "330 / 425",
        tag = "Endgame Gold",
        details = "Pools of Elemental Water yield Essence of Water & Globe of Water; open water yields Darkclaw Lobster, Large Raw Mightfish, and Winter Squid / Summer Bass.",
    },
    {
        name = "Lake Elune'ara (Sanctuary)",
        zone = "Moonglade",
        coords = "Central lake around Nighthaven",
        skillReq = "205 / 300",
        tag = "Zero-PvP Farm",
        details = "Safe sanctuary open-water farm for Nightfin Snapper (peak 00:00-06:00) and Sunscale Salmon (peak 12:00-18:00), plus easy Fishing Rack/Hut camp setup.",
    },
    {
        name = "SW Desolace Shellfish Traps",
        zone = "Desolace",
        coords = "Underwater west of Shadowprey Village (20-35, 70-85)",
        skillReq = "100 to equip",
        tag = "Hidden Pole",
        details = "Underwater Shellfish Traps have ~1% chance to contain Big Iron Fishing Pole (+20 Fishing, BoE). Aquatic Form or Underwater Breathing recommended.",
    },
    {
        name = "Wailing Caverns Entrance Pool",
        zone = "Wailing Caverns",
        coords = "Inside instance entrance cavern",
        skillReq = "55 / 150",
        tag = "Instanced Safe",
        details = "Zero-competition, PvP-free Deviate Fish farming without fighting over Barrens oasis spawns.",
    },
    {
        name = "Blackfathom Deeps — Gelihast",
        zone = "Blackfathom Deeps",
        coords = "Murloc shrine boss inside BFD",
        skillReq = "140 (Blueprint)",
        tag = "Camp Blueprint",
        details = "Gelihast drops Blueprint: Fishing Rack (unlocks Uncommon/Bloated fish buff + free lures + Fish Bowl stats at campfires).",
    },
    {
        name = "Sunken Temple — Jammal'an",
        zone = "Swamp of Sorrows (Instance)",
        coords = "Temple of Atal'Hakkar",
        skillReq = "300 (Blueprint)",
        tag = "Camp Blueprint",
        details = "Community-reported source for Blueprint: Fishing Hut (unlocks Rare fish buff + lures + Fish Bowl stats).",
    },
    {
        name = "Pagles' Pointe (Zul'Gurub)",
        zone = "Zul'Gurub",
        coords = "NW riverbank inside ZG",
        skillReq = "330 / 425",
        tag = "Hidden Boss",
        details = "Fish Zulian Mudskunk from Muddy Churning Waters and combine with Mudskunk Lure to summon the optional raid boss Gahz'ranka.",
    },
}