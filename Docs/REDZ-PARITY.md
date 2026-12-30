# Walver Hub vs Redz Hub: feature parity (v2.5.0)

This is an honest status list. ✅ = built and configurable. 🟡 = partly built or the names are a best guess that needs checking in game. ❌ = not built yet.

Nothing here has been run in a live Blox Fruits client by the author. Every remote name and every game-object name marked 🟡 must be checked in game before you rely on it.

| Area | Feature | Status | Where to set it |
|---|---|---|---|
| Farming | Auto Farm Level (quest for your level) | ✅ | Main → Auto Farm |
| Farming | Auto Farm Nearest | ✅ | Main → Auto Farm |
| Farming | Kill Aura, Bring Mobs | ✅ | Combat |
| Farming | Auto Boss (choose boss or nearest) | ✅ | Boss |
| Farming | Auto Elite Hunter | ✅ | Boss |
| Farming | Kill a specific mob | ✅ | Boss |
| Farming | Cake Prince progress | ✅ | Boss |
| Sea | Auto Sea Beast (generic) | 🟡 | Boss → Elite / Sea Beast |
| Sea | Sea Beast Filter (e.g. `Leviathan`) | ✅ | Boss → Sea Beast Filter |
| Sea | Sea Beast Hover Height | ✅ | Boss → Sea Beast Hover Height |
| Sea | Sea Beast Max Fight time | ✅ | Boss → Sea Beast Max Fight |
| Sea | Auto Sea Event (ships, sharks, sea crews) | 🟡 names are a guess | Boss → Auto Sea Event + Sea Event Names |
| Sea | Sea-to-sea travel | 🟡 server-side, depends on story and level | Teleport → Travel Between Seas |
| Leviathan | Dedicated hunt chain: heart > tails/segments > head > Frozen Watcher > Frozen Dimension > Spy | 🟡 built (v2.4.0), object names need checking in game | Boss → 🐋 Leviathan Hunt |
| Leviathan | Spy bribe with a fragment cap, readiness check, Tiki Outpost delivery | ✅ (v2.4.0) | Boss → 🐋 Leviathan Hunt |
| Christmas | Auto route: presents, gift boxes, Elves/Candy, Krampus, pickups, chimneys | 🟡 built (v2.4.0), object names need checking in game | 🎄 Christmas |
| Christmas | North Pole auto-detect (all seas) + manual mark, live status | ✅ (v2.4.0) | 🎄 Christmas |
| Christmas | Candy shops (2x EXP / fragments / hats / Sleigh) and Winter Gacha | ✅ (v2.4.0, spend only when ticked, off by default) | 🎄 Christmas → Shops & Gacha |
| Movement | Tween system (through walls, speed, arc, modes, stop) | ✅ | Settings → Tween System |
| Movement | Hover that does not drop, low-HP escape | ✅ | Safety → Low-HP Escape |
| Stats | Auto Stats, Auto Haki, Buso, skills | ✅ | Main, Combat |
| Fruit | Fruit collect, fruit ESP | ✅ (v2.4.1: range-capped, and the farmer collects during farms) | Fruit, ESP |
| Fruit | Rare fruit alert (Dragon/Kitsune/Leopard class) | ✅ (v2.4.1) | ESP → ⭐ Rare Fruit Alert |
| Fruit | Fruit store, fruit sniper alerts | ❌ | — |
| Raids | Auto Raid, Auto Dungeon | ❌ | — |
| Mastery | Fruit and sword mastery farm | ❌ (Auto Farm Nearest is the closest option) | — |
| Race | Race V4 (Temple of Time, Mirage, Dojo, Belt) | ❌ | — |
| Ship | Auto Ship (ship raids) | ❌ | — |
| Insurance | Item insurance: list items to protect. If one goes missing for ~9s, the hub grinds to get it back | ✅ (v2.3.0, not live-tested) | Safety → 🛡️ Item Insurance |
| Teleport | Islands, NPCs, safe spots | ✅ | Teleport |
| Teleport | Safe landing (raycast onto the real top surface) + sky hop + water guard | ✅ (v2.4.2, mock-tested) | Teleport → 🛡️ Safe Travel |
| Farming | Grind any mob by name (partial names, map-wide search) | ✅ (v2.4.2) | Boss → 🧟 Mob Name |
| ESP | Player / Enemy / Fruit / Chest / Island / Sea Beast / NPC ESP | ✅ (v2.4.1: island ESP fixed, distance labels, 90-object cap, no stale highlights) | ESP |
| Server | Auto hop when the server is empty | ✅ (v2.4.1, opt-in) | Misc → 👥 |
| Safety | Anti-AFK, staff auto-leave, auto-rejoin, safe mode, random breaks | ✅ | Safety, Misc |
| Safety | Smart Guard: anti-stuck re-planning, resume after death, lag guard | ✅ (v2.4.0, mock-tested) | Safety → 🧠 Smart Guard |
| Safety | Master pause (stops every automation loop, keeps the UI) | ✅ (v2.4.1) | Info → ⏸ Pause / Resume |
| Safety | Auto respawn clicks the game's respawn button | ✅ (v2.4.1) | Safety → 💀 Auto Respawn |
| Safety | Humanized pacing on attacks **and** remote calls | ✅ (v2.4.0) | Safety → 🎲 Humanized Attacks |
| UI | Themes, Info tab, Diagnostics report | ✅ | Settings, Info |
| Combat | Hover aura: float at a fixed height above the target, velocity/CFrame lock, ceiling clamp | ✅ (v2.5.0, mock-tested) | Combat → 🛰️ Hover Engine |
| Combat | Sphere kill aura (hits mobs below you), per-enemy cooldown, global hits/sec cap | ✅ (v2.5.0) | Combat → 💥 Kill Aura v2 |
| Combat | Silent hit through combat remotes | ⚠️ opt-in only, OFF by default (remote names need a live check) | Combat → ⚡ Hit Through Combat Remotes |
| Combat | Aim assist with lead + miss chance, dodge on damage | ✅ (v2.5.0, defaults off) | Combat → 🎯 Aim & Dodge |
| Farming | Bring mobs in front of you, offset/spread/cap/throttle/boss skip | ✅ (v2.5.0) | Main → 🧲 Bring Mobs (Void style) |
| Config | Schema v2 file, auto-save, auto-load, named profiles, clipboard export/import | ✅ (v2.5.0) | Settings → 🗂️ Config v2 |
| Config | Rebindable keybinds | ✅ (v2.5.0, 6 actions) | Settings → ⌨️ Keybinds |
| UI | Command palette over every control | ✅ (v2.5.0, 215 entries) | Settings → 🔎 Command Palette |
| UI | Log ring buffer + rate-limited toasts | ✅ (v2.5.0) | Info → 📜 Log & Toasts |
| Travel | Named waypoints using safe landing | ✅ (v2.5.0, mock-tested) | Teleport → 📍 Waypoints |
| Safety | Whitelist by name / user ID / friends | ✅ (v2.5.0) | Safety → 🤝 Whitelist & Friends |

## How to read the ❌ rows
Each one needs game-specific names (remotes, NPC names, raid chips, race items). Those are not checked in this codebase, so the hub doesn't guess them. Adding a feature without checking the names would make a toggle that does nothing, which is what caused the earlier stuck-toggle problems.

## What v2.5.0 adds and how it was checked
- **Hover engine** — `Tools.Hover` creates a `BodyVelocity` (+`BodyForce`) or a CFrame lock/platform, follows the ground height under you, and is torn down the moment the aura/feature turns off. Mock check: player at Y=20 with ground at Y=0 and Hover Height 30 ends at **Y≈32** with the body mover parented.
- **Sphere aura** — ranged targets are no longer filtered by Y, so a mob **30 studs below** the player is still hit (`test17`: 72 hits, 0 errors).
- **Silent hit is opt-in.** `Tools.Hit.Scan()` only picks the remote path when `⚡ Hit Through Combat Remotes` is ticked; default builds "Hit mode: weapon" and sends **zero** remote calls (`test18`), and with the toggle on, 44 remote fires and **0** local clicks (no double-attack).
- **Bring mobs v2** — placement is in front of the player with spread and caps; `test17` pulls a mob from 150 studs to **8 studs** in front.
- **Config v2** — save → mutate → load round-trips a value through `WalverHub/config_v2.json`; export writes schema 2 JSON to the clipboard and import restores it; profiles round-trip separately (`test17`).
- **Keybinds** — exact-name matching means one press toggles once (press L twice with Pause bound to L: on, then off) and "P" can never fire for "LeftShift".
- **Palette** — installed between `MakeWindow` and the first `MakeTab`, so its index is the real window (215 entries; `Find("hover")` returns 7).
- **Waypoints** — save at (500,60,500), teleport from the origin lands at **(500,65,500)** via `exact` landing; the dropdown refreshes after save/delete.
- **Dodge** — 30-stud dodge now moves ~15–30 studs instead of being pulled to the nearest island (the old `NearbyLand` fallback could jump 300+ studs).
- **Whitelist** — name and user-ID matching both verified against a mock player.
- **Local budget** — the whole pass still compiles to **199 top-level locals** (Roblox hard limit: 200); new UI state lives on `Tools.*` instead of new `local`s.

## What v2.4.2 fixes and how it was checked
- **Teleport drowned you / left you under the island.** The old code placed you `marker + 5 studs`. Location markers sit inside the island mesh or out on the water, and under Safe Mode the "instant" button fell back to a 350 studs/s straight flight across open sea — both fatal. `Tools.Safe` now: raycasts down from 400 studs to find the walkable **top** surface (ignoring water, cliff faces, mobs and players), falls back to the nearest island part's top when there is no floor under the marker, sky-hops (default 240 studs up) then descends vertically for trips over 250 studs, re-checks your height after landing, and runs a **water guard** once a second that returns you to the last solid ground if you swim or drop under the map.
- **Applied everywhere:** Teleport tab, quest-NPC travel, fruit/chest pickups, Christmas route, Leviathan heart delivery / Frozen Dimension / Spy, and the Boss-tab go-to buttons.
- **Any-mob grinding:** `FindEnemy` now matches partial names and falls back to a bounded `workspace`/`Map` scan for live Humanoid models, and `GetSpawnPos` matches partial spawn names too.
- **Christmas one-switch:** `🎁 Auto Collect All Gifts` sets route + presents + boxes + pickups and syncs the individual toggles; spending options stay off.
- **Testing (mock only):** floating-island teleport whose marker is *below* the island (lands at the top, Y=224 vs island top 210), water-guard rescue from Y=-60 (returns to 230 + notice), real Teleport-tab button click, Christmas master toggling all four settings, partial-name farming of a `Map` mob (114 clicks), plus all previous suites still passing.

## What v2.4.1 fixes and how it was checked
- **Island ESP was dead code.** It scanned `workspace:GetChildren()` for a **Model** whose name equalled a `GetLocationNames()` entry (or contained "island") and required a `BasePart`. In Blox Fruits most islands live under `workspace.Map` / are `_WorldOrigin.Locations` CFrame markers, so it found nothing and the toggle did nothing. It now scans `workspace` plus Map/Island/location folders and, if no island model matches, falls back to the game's own location markers — the same list the Teleport tab uses — so the toggle always draws labels.
- **ESP is bounded.** Categories are nearest-first, capped by 📏 ESP Render Distance (default 1500) and 90 objects total, so ESP cannot be the reason frames drop. Labels carry distance (and HP / bounty), and switching all ESP off clears every highlight instead of leaving stale glows.
- **The collector and the farmer no longer fight.** While a farm mode is on, `FindTarget` returns a nearby fruit/chest as the top-priority target and `FarmStep` collects it; the standalone `CollectLoop` stands down (`AnyFarmActive()`), which is what caused jitter and missed targets before. 📏 Auto Collect Range keeps pickups local.
- **Real bugs found by the rewrite:** the fruit cache compared `tick()` (which starts near 0) against `0`, so the first scans returned a permanently empty list; `FirePrompts` and `GoToModel` were declared *after* `FarmStep`, so collecting during a farm threw `attempt to call a nil value`.
- **Smarter defaults:** random-order, staggered skill bursts (max 3 per burst), auto respawn that clicks the respawn button, empty-server hopping, rare fruit alerts and a one-button master pause.
- **Testing:** mock harness only (no Roblox client here). Suites cover island ESP via markers **and** via a real island model, render-distance capping, clear-on-off, label text, all-ESP-on, farm+collect priority (in range and out of range), pause freeze/resume, rare fruit alert, empty-server hop, plus a sweep that toggles all 69 boolean and 28 numeric settings with zero loop errors.

## What v2.4.0 adds and how it was checked
- **Christmas**: the island is found from the game's own `_WorldOrigin.Locations` list (no hardcoded coordinates), then the route picks the highest-value step that is currently available. Presents, boxes, Elves, Krampus, drops, chimneys and the shops all match by **name parts**, so a rename in a future update degrades to "not found yet" instead of breaking.
- **Leviathan**: segment/head detection by name parts, heart priority over everything else, harpoon via the Beast Hunter tool, delivery to Tiki Outpost.
- **Smart Guard**: anti-stuck only fires when a farm mode is ON and nothing has moved (or been killed) for 4 minutes; the lag guard only slows pacing, it never stops the farm.
- **Testing**: all of the above plus every new toggle/button callback was run in a mock Roblox harness (route to the island, present prompt, gift box fight, shop/gacha prompts, chimney prompt, heart harpoon + delivery, spy interaction, death/resume, 800 s idle anti-stuck run, farm/event conflicts, turning a mode off mid-fight). Event object names still need a live check.

## Hub limits to know about
- Roblox allows 200 top-level locals per script chunk. The main hub file sits at 199, so new features must go into the existing tables (`Tools`, `Tools.ESP`, `Tools.Safe`, `Tools.Christmas`, `Tools.Leviathan`, `Tools.Guard`), never new top-level locals.
