# Lucky Catch — WoW: Forever Fishing HUD & Guide

An all-in-one fishing companion built for **World of Warcraft: Forever**. Pairs an auto-hiding fishing HUD with a searchable 5-tab reference guide tracking zone caps, 6-hour server-time catch windows, live AH/vendor prices, Gold/hr, container drops, escapes, and skill-up progress.

## Features
* **Smart Fishing HUD:** Auto-shows on your first Fishing cast if hidden, auto-hides when unequipping a fishing pole, and cycles across 3 pages (**Top Zone Catches**, **Current Session**, **All-Time Catches**).
* **AH / Vendor Price Toggle:** Flip between Auctionator (v1 API) market prices and vendor sell prices live from the HUD or Guide.
* **Buffs, Lures & Cooldowns:** Separate HUD lines with timers for **Uncommon Fishing**, **Rare Fishing**, **Fish Bowl**, **Shiny Silver Coin**, fishing **Well Fed** buffs, active pole lures, and camp/item cooldowns.
* **Container Loot Tracking:** Logs items and raw coin from opened clams, trunks, bloated fish, and custom Forever boxes—replacing unopened container estimates mid-session for accurate Gold/hr.
* **Skill-Up & Escape Tracking:** Tracks catches per Fishing point up to 300 (auto-hides once maxed), warns at rank caps (`75`/`150`/`225`), and logs `"Your fish got away!"` escapes per zone.
* **5-Tab Fishing Guide:** Current Zone, searchable/sortable All Fish & Prices with a 6-hour Fish Inspector Panel, Enhancements & CDs, Hidden Spots, and Session & Rates.

## Slash Commands
* `/lc` — Toggle the Fishing Guide
* `/lc hud` — Show or hide the Fishing HUD
* `/lc reset` — Reset the current fishing session (keeps all-time stats)

## Installation
1. Download the latest release zip from **CurseForge** or **GitHub Releases**.
2. Extract the `LuckyCatch` folder into `_forever_\Interface\AddOns\`.
3. Restart the game or run `/reload`.

## License
MIT License — see [LICENSE](LICENSE).