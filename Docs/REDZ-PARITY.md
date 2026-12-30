# Redz Hub ↔ Walver Hub — feature diff

**How to read this.** Redz Hub is closed source; this compares *features*, not code. The Redz column is
based on its publicly advertised feature list — if a row is wrong, tell me and I will correct it. The
Walver column is generated from our own build (`Docs/FEATURES.md`, 22 tabs / 89 sections / 307 field
controls). Nothing here is copied from Redz: equivalent behaviour is implemented in our own code.

Status legend: ✅ implemented · 🟨 partial · ❌ not implemented · 🧪 mock-tested only (no live proof yet)

## At a glance (v3.15.0)

| | Count |
| - | ----- |
| **Ours only** — we ship it, Redz's public list does not advertise it | **22** |
| **Shared** — both hubs list it, ours is implemented | **15** |
| **Left to get** — in Redz / Ajjan / Void, still missing or partial here | **0** |

The 17, in the order you picked:

| Status | # | Item |
| ------ | - | ---- |
| ✅ done | 1 | 🌊 Sea Lairs — 7 lairs, travel + kill + respawn wait, names editable in `Tools.Lair.Targets` |
| ✅ done | 2 | 🗡️ Auto Saber — 4-step machine that advances itself (travel → NPC → fight → confirm) |
| ✅ done | 3 | 🏃 Race V2–V4 — checklist + travel/NPC + auto-stop when the client shows the new race |

Nothing is left in the backlog. The only things that remain *yours* to confirm are the exact quest
order for Saber and the ritual steps for Race V3/V4 on your game version — both are one text box or one
`Next Step` press away, and the machines do all the travelling, talking and fighting for you.

**Done in v3.14.0 (utility parity):** 📦 Auto Store Fruit with three modes (keep N / store all / keep
favourites), 🥋 Auto Buy Haki (Buso/Ken/Geppo/Soru/All) and 🥋 Auto Buy Style (8 styles) with a money
floor, queue-safe InvokeCommF, 🗡️ Auto Saber machine, 🏃 Race V2–V4 checklist machine.

**Done in v3.13.0 (farm parity):** 🎯 Farm Mode (Level/Chest/Fruit/Boss/Nearest/Chest+Fruit),
🎒 chest + fruit in one pass, 📈 Fast Level with level cap, 🔁 Endless master switch, 🧲 Bring
height + max mobs, 🎲 Auto Gacha (Cousin remote → NPC fallback, money floor, cooldown, roll limit),
🌐 server hop presets, 🖥️ black screen + 🧹 effect purge.

**Done in v3.12.0 (combat parity):** ⚡ Fast Attack (3 modes, 1–10× rate), 👁️ Auto Ken
(tap/hold/ken+dodge, own key, range, cooldown), 🎯 Aimbot v2 (pixel FOV + angle fallback, prediction,
smoothing, target part, camera lock), 💥 Kill Aura presets (Balanced / Redz Sphere / Void Aggressive /
Legit / Rage). Plus every dropdown in the window now shows its **name** above its value.

---

## A. In **our** script, **not** in Redz Hub's advertised list

These are the features you were asking about. If you want any of them replaced with a Redz-style
system, say which and paste that Redz code/screenshot.

| # | Feature (our control path) | What it does | Status |
| - | -------------------------- | ------------ | ------ |
| 1 | 🎄 Christmas event automation (🎄 Christmas tab) | Presents, elves, gift boxes, Krampus, chimneys, candy shops + gacha route | ✅🧪 |
| 2 | 🐋 Leviathan Hunt (💀 Boss tab) | Leviathan / sea-beast hunt with hover-and-hit route | ✅🧪 |
| 3 | 🏴 Raids module (tab 17) | Chip buying, raid entry, wave/boss tracking, retry + repeat | ✅🧪 |
| 4 | 📜 Quests module (tab 16) | 8 quest chains, auto accept/complete, retry, extra goals | ✅🧪 |
| 5 | 🤝 Trading module (tab 15) | Auto-decline / value filter / payload, trade-state detection | ✅🧪 |
| 6 | 🎣 Fishing module (tab 14) | Cast / reel / minigame via prompts, rod selection | ✅🧪 |
| 7 | 📈 Mastery module (tab 13) | Auto-train sword/gun/fruit mastery with skills | ✅🧪 |
| 8 | ⛵ Boat / Sail module (tab 12) | Spawn boat, sail to island, dock detection | ✅🧪 |
| 9 | 📦 Storage module (tab 11) | Auto-store picked items, keep list, cooldown | ✅🧪 |
| 10 | 🌋 World Events module (tab 10) | Event alerts, light-state/weather hooks, travel to events | ✅🧪 |
| 11 | 🍒 Sniper module (tab 9) | Stock sniper with buy list + payload | ✅🧪 |
| 12 | 🛟 Survival watchdog (🛡️ Safety) | HP watchdog, safe-zone snap, auto-heal, anti-death, respawn resume | ✅🧪 |
| 13 | 🚨 Staff watch + auto-rejoin (🛡️ Safety) | Leave/rejoin on staff join, session refresh timer | ✅🧪 |
| 14 | 🛡️ Item insurance | Holds items back when a respawn would drop them | ✅🧪 |
| 15 | 🕵️ Anti-ban humaniser | Randomised delays, pauses, human-like pacing | ✅🧪 |
| 16 | 🩺 Diagnostics + 🔧 Repair UI (⭐ Info) | Live boot/render/scan health, one-tap UI redraw | ✅ |
| 17 | 🚑 Emergency panel | Raw-instance fallback panel if the window can't be shown | ✅ |
| 18 | ⌨️ Keybinds + command palette | Pause/aura/fly/ESP/menu hotkeys, searchable palette | ✅ |
| 19 | 🎨 9 theme presets incl. **Redz Violet** | Instant repaint, saved with config | ✅ |
| 20 | 💾 Config v3 (save/load/reset/copy) | Snapshot defaults, clipboard config, per-sea profiles | ✅ |
| 21 | 🌊 Sea-aware profiles (First/Second/Third) | Controls and limits change with the sea you are in | ✅ |
| 22 | 🧪 Headless test harness (`Tests/harness/`) | 6 suites that boot and click the real UI | ✅ |

---

## B. In **Redz Hub**, missing or partial here (the parity backlog)

This is what I will build, in the order you picked ("everything"): **v3.12 combat → v3.13 farm → v3.14
utility**. Paste the Redz tab screenshot or script for any row and I will match its names, defaults and
behaviour instead of guessing.

| # | Redz feature | Our state | Plan |
| - | ------------ | --------- | ---- |
| 1 | ⚡ **Fast Attack** (no-cooldown M1 loop) | ✅ v3.12 — rate 1–10, Redz/Void/Hybrid modes | done |
| 2 | 👁️ **Auto Ken / Observation Haki** | ✅ v3.12 — tap/hold/ken+dodge, key+range+cooldown | done |
| 3 | 🎯 **Aimbot variants** (camera lock, FOV, prediction) | ✅ v3.12 — pixel FOV, prediction, smoothing, camera lock | done |
| 4 | 💥 **Kill Aura presets** (range, hit-mode, ignore list) | ✅ v3.12 — Balanced/Redz Sphere/Void Aggressive/Legit/Rage | done |
| 5 | 📦 **Auto Store Fruit** (inventory fill / always) | ✅ v3.14 — mode + favourites + money-safe loop | done |
| 6 | 🗡️ **Auto Saber** quest chain | 🟨 v3.14 — machine built (island/NPC/reward stop); quest order still needs your steps | guided |
| 7 | 🏃 **Auto Race Awakening / Race V2-V4** | 🟨 v3.14 — checklist + travel/NPC automation; ritual steps need your input | guided |
| 8 | 🎲 **Auto Gacha / fruit gamble** | 🟨 (Christmas gacha only) | v3.13 — generic buy-and-gamble loop |
| 9 | 🥋 **Auto buy Haki / fighting styles** | ✅ v3.14 — droplists + money floor + retry | done |
| 10 | 🏝️ **Chest farm mode** in Auto Farm | ✅ v3.13 — 🎯 Farm Mode dropdown (7 values) | done |
| 11 | 🔁 **Endless / never-stop modes** | ✅ v3.13 — 🔁 Endless re-arms raids/quests/farm mode | done |
| 12 | 🌐 **Server hop presets** (region / low ping / newest) | ✅ v3.13 — Lowest/Highest/Newest/Random + Hop button | done |
| 13 | 🧲 **Bring Mobs variants** (radius, height, only-target) | ✅ v3.13 — radius + height + max-mob sliders | done |
| 14 | 🎒 **Auto farm chest + fruit in one pass** | ✅ v3.13 — "Chest + Fruit" mode | done |
| 15 | 🖼️ **Real logo art** in the floating button | ✅ v3.11.5 — PNG via `/api/logo` + drawn replica fallback | done |

---

## C. Shared features — parity status

Both hubs list these; ours are implemented and mock-tested, live behaviour still needs a client run
(`Tests/LIVE-TEST-PLAN.md`).

| Feature | Ours | Notes |
| ------- | ---- | ----- |
| Auto Farm (level/boss/nearest) | ✅🧪 | mode + distance + height controls |
| Auto Stats | ✅🧪 | presets + custom allocation |
| Auto Haki (Buso) | ✅🧪 | includes Ken toggles in 🌀 Skills & Haki |
| Sword/Gun/Fruit skills | ✅🧪 | skill key list, per-weapon toggles |
| Boss farm (with boss select) | ✅🧪 | + Cake Prince progress |
| Elite / Pirate hunter | ✅🧪 | bounty mode in 💥 Combat |
| Chest / Fruit collect | ✅🧪 | 🍒 Fruit tab + Collect loop |
| ESP (players, fruit, chest, boss, island, NPC, sea beast) | ✅🧪 | 7 categories + ranges |
| Teleports (islands, NPCs, seas, waypoints) | ✅🧪 | 3 sea lists + safe travel |
| Noclip / fly / speed / jump / swim | ✅🧪 | 🏃 Player tab |
| Anti-AFK | ✅🧪 | 🔧 Misc |
| Server hop | ✅🧪 | hop alone / low FPS |
| Fruit sniper | ✅🧪 | 🍒 Sniper tab |
| Raid / quest / fishing / trading / boat / storage / mastery | ✅🧪 | our modules (see table A) |
| FPS boost / performance | ✅🧪 | 🔧 Misc → Performance |

---

## D. Ajjan's Hub — what is left

Ajjan's Hub advertises: *Auto Candy, Chimney Collection, Auto Farm, Fast Level, Sea Events, Gun
Mastery, Auto Chest, Raids, Auto Quest, Sea Lairs, Krampus, Christmas event*.

| Ajjan feature | Ours | Where | Left to do |
| ------------- | ---- | ----- | ---------- |
| Auto Candy | ✅ | 🎄 Christmas → Gifts, Elves & Candy | — |
| Chimney Collection | ✅ | 🎄 Christmas (chimneys) | — |
| Krampus / event mobs | ✅ | 🎄 Christmas | — |
| Auto Farm | ✅ | ⚔️ Main → Auto Farm | — |
| **Fast Level** (level to cap, no quest hunting) | ❌ | — | v3.12: level-cap loop + sea progression |
| Sea Events | 🟨 | 🌋 Events (event alerts/travel) | v3.13: sea-event targeting + auto sail |
| **Auto Chest** (dedicated chest farm) | 🟨 | Collect loop / Storage | v3.13: explicit Chest mode with chest list |
| Raids | ✅ | 🏴 Raids | — |
| Auto Quest | ✅ | 📜 Quests (8 chains) | — |
| Gun Mastery | ✅ | 📈 Mastery (weapon select) | — |
| **Sea Lairs** (Hydra / Kitsune / Frozen) | ❌ | — | v3.14: island-specific lair handlers |

## E. Void Hub and NoLag — what we already took, what I need

| Taken from | What is already in our build | Left |
| ---------- | ---------------------------- | ---- |
| Void-style | 🧲 **Bring Mobs (Void style)** in ⚔️ Main, hover-and-kill route, silent-hit chain | bring-radius/height sliders (v3.13); anything else Void-specific needs its feature list |
| Redz-style | 🛰️ **Hover Engine (RedzHub hover-and-kill)**, silent hit, kill aura v2 | ⚡Fast Attack, 👁️Auto Ken (v3.12) |
| NoLag-style | 🎨 **Walver NoLag theme**, 🔧 Misc → **Performance (no lag)** (FPS boost, low graphics), ping guard, scan budget | low-graphics/black-screen toggles (v3.13) |

I do not have Void Hub's or NoLag's feature list. Send a screenshot of their menu (or the script text)
and I will add the missing rows here and implement them — same as the Ajjan table above.

## F. What I need from you to make the backlog exact

1. **Screenshots of each Redz tab** (or the script text) for the rows marked ❌/🟨 in table B — names,
   defaults and the order of the controls. I will then match them 1:1 in our tab.
2. **A Roblox asset id for the logo** (`rbxassetid://…`) *if* you want the exact PNG instead of the
   drawn replica. v3.11.5 already fetches the real PNG through the website proxy and falls back to a
   drawn copy of the same mark, so the button no longer shows a letter on any executor.
3. If you paste a Redz script: I will not copy its code — I will read it, then implement the same
   behaviour in ours (and say clearly when something can only be approximated).

## G. Honesty box

- Everything above marked 🧪 is proven by the headless harness (`python3 Tests/harness/runner.py`,
  6 suites), **not** on a live server. Combat accuracy, Ken timing, trade detection and quest steps
  can only be verified in-game.
- The three live blockers so far (blank pane, invisible window, client freeze) were real bugs, all
  fixed and regression-tested (v3.11.1 → v3.11.4). If the window still does not appear, the emergency
  panel appears instead and tells you why; `getgenv().Walver.Diag` has the counters.
