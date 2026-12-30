# Walver Hub — every GUI feature (v2.4.2)

Complete window inventory, generated from `Games/BloxFruits.luau` — the exact file the
website loadstring serves (`https://walver-hub.vercel.app/api/lua?file=main.luau`).

- **13 tabs**, **161 interactive controls** in the Third Sea (**160** in First/Second — the
  🍰 Farm Cake Mobs toggle only exists in the Third Sea), plus 48 section headers and 23 live info blocks.
- Counts below are what the running hub actually builds: 71 toggles · 40 buttons · 31 sliders ·
  11 dropdowns · 8 text boxes (the generated file was verified against the live control list).
- Every control is wired to a loop or an action; the mock harness runs all callbacks plus a sweep
  that flips all 69 boolean and 28 numeric settings with zero loop errors.
- Mock-tested only — the hub has never been run in a live Blox Fruits client.

| Tab | Toggles | Buttons | Sliders | Dropdowns | Text boxes | Sections |
|---|---|---|---|---|---|---|
| ⭐ Info | 0 | 5 | 0 | 0 | 0 | 8 |
| ⚔️ Main | 5 | 3 | 3 | 2 | 0 | 3 |
| 🎄 Christmas | 13 | 4 | 1 | 0 | 2 | 3 |
| 💥 Combat | 4 | 0 | 2 | 1 | 0 | 3 |
| 💀 Boss | 9 | 5 | 5 | 1 | 3 | 5 |
| 🏃 Player | 7 | 1 | 3 | 0 | 0 | 2 |
| 👁️ ESP | 10 | 1 | 1 | 0 | 0 | 3 |
| 🍒 Fruit | 2 | 1 | 1 | 0 | 0 | 1 |
| 🗺️ Teleport | 2 | 11 | 2 | 2 | 0 | 5 |
| 🛒 Shop | 0 | 2 | 0 | 1 | 0 | 2 |
| 🔧 Misc | 3 | 3 | 1 | 0 | 0 | 2 |
| 🛡️ Safety | 13 | 2 | 6 | 1 | 3 | 7 |
| ⚙️ Settings | 3 | 2 | 6 | 3 | 0 | 4 |
| **Total** | **71** | **40** | **31** | **11** | **8** | **48** |

Legend: ☑️ toggle · 🔘 button · 🎚️ slider · 📋 dropdown · ⌨️ text box · *italic = live info block*

> **Total clarifies one thing:** 71 toggles counts the Third-Sea-only Cake Prince toggle, so a
> First/Second Sea session shows 160 controls and a Third Sea session shows 161.

---

## ⭐ Info

> *live info block*

### 📌 Status — what the hub is doing right now

> *live info block*

### 👤 Player Profile

> *live info block*

### 🌍 Server Info

> *live info block*

### 📊 Session Stats

> *live info block*

### 🛡️ Protection

> *live info block*

- 🔘 **⏸ Pause / Resume All Automation** — Freezes every farm, event, collector and guard action without re-executing the hub. Press again to resume.

### 🩺 Diagnostics

> *live info block*

- 🔘 **📋 Copy Diagnostics Report** — Copies the health report. Paste it in Discord when a feature doesn't work.

### 💬 Community

### 🔗 Quick Links

- 🔘 **📋 Copy Loadstring** — Copies the always-up-to-date loadstring
- 🔘 **🆔 Copy Job ID** — Share your server's Job ID
- 🔘 **💬 Copy Discord Invite**
---

## ⚔️ Main

### ⚔️ Auto Farm

- ☑️ **⚔️ Auto Farm Level** — Accepts the quest for your level and farms that enemy *(off by default)*
- ☑️ **🎯 Auto Farm Nearest** — Attacks the closest enemy (no quest needed) *(off by default)*
- ☑️ **🖱️ Auto Click** — Repeatedly clicks to attack while farming *(on by default)*
- ☑️ **🧲 Bring Mobs** — Pulls same-name enemies to the one you are attacking *(off by default)*
- 🎚️ **🧲 Bring Distance** — Max studs away mobs are pulled from *(50–500, step 10; default 200)*
- 🎚️ **🛫 Farm Height** — How high above the enemy you hover while farming *(0–100, step 1; default 15)*
- 🔘 **🎯 Teleport To Target Enemy** — Instantly moves above the quest/nearest enemy

### ⚔️ Weapons

- 📋 **⚔️ Select Tool** — Weapon used by Auto Farm / Kill Aura / Auto Click *(default "None")*
- 🔘 **🔄 Refresh Weapons** — Re-scan your backpack for tools

### 🧠 Auto Stats

- 📋 **🧠 Stat** — Stat points are added to *(default "Melee")*
- 🎚️ **📊 Points Per Click** *(10–1000, step 10; default 50)*
- ☑️ **🧠 Auto Add Points** — Repeatedly spends points on the selected stat *(off by default)*
- 🔘 **⚡ Add Points Now**
---

## 🎄 Christmas

### 🎄 Christmas Event (Update 31)

> *live: While the event is live the North Pole exists in EVERY sea (First: beside Frozen Village | Second: near Cursed Ship | Third: the Candy Cane island in Sea of Treats). *

- ☑️ **🎄 Auto Christmas Event** — Runs the whole route below: Krampus > elves > gift boxes > chimneys > presents > shops *(off by default)*
- 🔘 **🧭 Teleport To North Pole** — Flies to the island the hub found
- 🔘 **📌 Mark North Pole Here** — Use this once if the hub cannot find the island: stand on it, then press
- 🔘 **🧹 Clear North Pole Mark**
- 🔘 **🎁 Collect Everything (one pass)** — Runs a single Christmas pass with the toggles below
> *live: Turn on Auto Christmas Event to start.*

### 🎁 Gifts, Elves & Candy

- ☑️ **🎁 Auto Collect All Gifts (one switch)** — Turns on the Christmas route + free-fruit presents + gift boxes + drop pickups together. Candy-spending options stay OFF *(off by default)*
- ☑️ **🎁 Free Fruit Presents** — Holds the present circle at the big tree and opens any present that spawns *(on by default)*
- ☑️ **📦 Break Gift Boxes** — Fights the gift boxes scattered around the island (Candy / Ornaments / Stockings / thieves) *(on by default)*
- ☑️ **🧝 Farm Elves (Candy)** — Farms every enemy whose name matches the list below - Elves drop Candy *(on by default)*
- ⌨️ **🧝 Elf Name Parts** — Comma separated. Add names here if the event renames its mobs *(default "Elf")*
- ☑️ **👹 Fight Krampus** — Krampus needs 10 Stockings + 30 Ornaments - the hub fights it whenever it is up *(on by default)*
- ☑️ **🧺 Pick Up Drops** — Walks over Ornaments, Stockings and Candy drops *(on by default)*
- ☑️ **🏠 Santa Chimney Deliveries** — Tries the chimney route on the island houses (10-70 Candy each). Off by default because the route is timing sensitive *(off by default)*
- ⌨️ **📦 Gift Box Name Parts** — Comma separated names of the breakable boxes *(default "Gift Box, GiftBox, Present Box, Crate")*
- 🎚️ **🛫 Christmas Hover Height** — How high above elves / boxes / presents the hub hovers *(5–60, step 1; default 16)*

### 🛒 Shops & Gacha (spends your candy)

> *live: These options SPEND Candy: Magic Elf 2x EXP (50), Greedy Elf fragments (50/100), Santa Claws Elf Hat (250) / Santa Hat (500) / Sleigh (1,000), Winter Gacha (250 per roll, 1 hour cooldown). They are OF…*

- ☑️ **🛒 Auto Buy From Candy Shops** — Walks to Magic Elf / Greedy Elf / Santa Claws and buys the items ticked below *(off by default)*
- ☑️ **⚡ Buy 2x EXP (50 Candy)** *(on by default)*
- ☑️ **💎 Buy Fragments (50/100 Candy)** *(off by default)*
- ☑️ **🎩 Buy Elf / Santa Hat & Sleigh** — 250 / 500 / 1,000 Candy *(off by default)*
- ☑️ **🎰 Roll Winter Gacha** — Spends 250 Candy per roll. The machine allows one roll per hour *(off by default)*
---

## 💥 Combat

### 💥 Kill Aura

- ☑️ **💥 Kill Aura** — Pulls every enemy near you into range and attacks *(off by default)*
- 🎚️ **💥 Kill Aura Range** — Studs around you that count as 'in range' *(10–300, step 5; default 40)*

### 🔫 Bounty Hunter

- ☑️ **🔫 Auto Farm Players (Bounty)** — Hunts the nearest player and fights them *(off by default)*
- 🎚️ **🛫 Hunter Height** — How high above the target player you hover *(5–60, step 1; default 12)*

### 🌀 Skills & Haki

- ☑️ **🌀 Use Skills** — Presses the selected skill keys while farming *(off by default)*
- 📋 **🎮 Skill Keys** — Which keys count as skills
- ☑️ **🥋 Auto Buso Haki** — Turns Buso Haki on automatically (needs it unlocked) *(off by default)*
---

## 💀 Boss

### 💀 Boss Farm

- 📋 **💀 Boss** — Pick a boss, or None to attack any known boss nearby *(default "None")*
- ☑️ **💀 Auto Boss Farm** — Farms the selected boss (or any boss in the list) *(off by default)*
- 🔘 **🔄 Refresh Bosses** — Adds bosses currently in the server to the list

### 🍰 Cake Prince Progress

- ☑️ **🍰 Farm Cake Mobs (Prince Progress)** — Kills Head Baker / Baking Staff / Cake Guard / Cookie Crafter to fill the Cake Prince spawn bar *(off by default; Third Sea only)*
> *live: Cake mobs only exist in the Third Sea — this section activates automatically when you travel there.*

### 👾 Elite / Sea Beast

- ☑️ **👾 Auto Elite Hunter** — Farms elite enemies (name contains 'Elite') *(off by default)*
- ☑️ **🐙 Auto Sea Beast** — Farms the nearest sea beast *(off by default)*
- ⌨️ **🐙 Sea Beast Filter** — Comma-separated name parts (e.g. Leviathan). Empty = any sea beast *(default "")*
- 🎚️ **🐙 Sea Beast Hover Height** — Studs above the sea beast while you attack *(10–150, step 5; default 40)*
- 🎚️ **⏱️ Sea Beast Max Fight (s)** — Skip a sea beast that takes longer than this *(60–600, step 30; default 240)*
- ☑️ **⛵ Auto Sea Event** — Farms sea event enemies (names below). Names are a best guess - check them in game *(off by default)*
- ⌨️ **⛵ Sea Event Names** — Comma-separated name parts to farm during sea events *(default "Shark, Piranha, Terror Shark, Fish Crew, Ghost Ship")*

### 🧟 Kill Specific Mob

- ⌨️ **🧟 Mob Name** — Any mob / boss name - partial names work (Band, Sea Sold). Searched in Enemies first, then across the map, so event mobs and bosses that spawn elsewhere work too *(default "")*
- ☑️ **🧟 Auto Kill Mob** — Farms the mob named above (teleports to its spawn) *(off by default)*

### 🐋 Leviathan Hunt (Third Sea)

> *live: Leviathan needs: Third Sea, a group of 5+ players, Sea Danger Level 6, then either a Spy bribe (6,000 Fragments over two payments) or a Frozen Dimension sea event. *

- ☑️ **🐋 Auto Leviathan Hunt** — Runs the whole chain: heart > segments > head > watcher > dimension > spy *(off by default)*
- ☑️ **🕵️ Bribe The Spy (Fragments)** — Pays the Spy when you have at least the fragment cap below. Never spends below it *(off by default)*
- 🎚️ **💎 Fragment Cap For Bribe** — Only bribe when you have this many Fragments (two payments total about 6,000) *(2000–20000, step 500; default 6000)*
- ☑️ **🚚 Auto Deliver The Heart** — Harpoons the Heart and flies it to Tiki Outpost (needs a Beast Hunter harpoon) *(on by default)*
- 🎚️ **🛫 Leviathan Hover Height** — How high above a segment / head the hub hovers *(10–80, step 5; default 25)*
- 🎚️ **⏱️ Leviathan Max Fight (s)** — Give up on one segment / head after this long and re-plan *(60–1200, step 60; default 600)*
- 🔘 **📊 Check Leviathan Readiness** — Shows sea, fragments, players and danger level
- 🔘 **🧭 Go To Frozen Dimension** — Flies to the dimension if it is up
- 🔘 **📍 Go To Tiki Outpost** — Flies to Tiki Outpost (heart delivery spot)
- 🔘 **⚔️ Attack Leviathan Now** — One manual pass: tails/segments first, then the head
> *live: Turn on Auto Leviathan Hunt to start.*

---

## 🏃 Player

### 🏃 Movement

- ☑️ **🏃 WalkSpeed** *(off by default)*
- 🎚️ **🏃 WalkSpeed Value** *(16–500, step 1; default 50)*
- ☑️ **🦘 JumpPower** *(off by default)*
- 🎚️ **🦘 JumpPower Value** *(50–500, step 5; default 100)*
- ☑️ **🕊️ Fly** — WASD + Space/Ctrl to fly around *(off by default)*
- 🎚️ **🕊️ Fly Speed** *(10–300, step 5; default 75)*
- ☑️ **👻 Noclip** — Walk through walls *(off by default)*
- ☑️ **🦘 Infinite Jump** *(off by default)*

### 🛡️ Other

- ☑️ **🛡️ No Stun** — Disables ragdoll / knockdown states *(off by default)*
- ☑️ **💤 Anti AFK** — Stops the 20 minute idle kick *(on by default)*
- 🔘 **💀 Reset Character** — Respawn (stuck? use this)
---

## 👁️ ESP

### 🔆 Visuals

- ☑️ **🔆 Fullbright** — Brightens the map and removes fog *(off by default)*

### 👁️ ESP

- ☑️ **🔴 Player ESP** — Highlights players and shows bounty *(off by default)*
- ☑️ **🟠 Enemy ESP** — Highlights enemies with remaining HP *(off by default)*
- ☑️ **🟢 Fruit ESP** — Highlights devil fruits on the ground *(off by default)*
- ☑️ **🟡 Chest ESP** — Highlights chests *(off by default)*
- ☑️ **🔵 Island ESP** — Highlights every island with its name + distance. Finds island models, and falls back to the game's own location markers so it always works *(off by default)*
- ☑️ **🩵 Sea Beast ESP** — Highlights sea beasts *(off by default)*
- ☑️ **🟣 NPC ESP** — Highlights quest givers and NPCs *(off by default)*

### 📏 Range & Labels

- 🎚️ **📏 ESP Render Distance** — Objects farther than this are skipped. Lower = more FPS, higher = more information *(300–5000, step 100; default 1500)*
- ☑️ **📐 Distance In Labels** — Shows the distance to every ESP label (e.g. Bandit [42] · 118m) *(on by default)*
- ☑️ **⭐ Rare Fruit Alert** — Notifies you when a rare fruit (Dragon, Kitsune, Leopard, Dough, Spirit...) spawns in the server *(off by default)*
- 🔘 **🧹 Clear All ESP**
---

## 🍒 Fruit

### 🍒 Collect

- ☑️ **🍒 Auto Collect Fruit** — Flies to ground fruits and picks them up *(off by default)*
- ☑️ **🎁 Auto Collect Chest** — Flies to chests and opens them *(off by default)*
- 🎚️ **📏 Auto Collect Range** — Only fruit/chests within this distance are picked up (keeps the grind on track) *(100–5000, step 100; default 800)*
- 🔘 **🍒 Collect Nearest Fruit Now**
> *live: Enable 🟢 Fruit ESP + 🍒 Auto Collect Fruit and the hub handles the rest. While a farm mode is running the farmer picks fruit/chests up itself (a fruit becomes the top-priority target), so you never get…*

---

## 🗺️ Teleport

### 🗺️ Locations

- 📋 **🗺️ Location** — Islands / key locations in the current sea
- 🔘 **⚡ Teleport** — Safe instant teleport: hops to the sky above the island, then drops onto its top surface (never inside it or in the sea)
- 🔘 **🕊️ Tween To Location** — Same safe landing, but you watch the flight
- 🔘 **📜 Teleport To Quest NPC** — Moves you to the NPC for your current level quest
- 🔘 **⏹ Stop Movement** — Stops the current tween now

### 🛡️ Safe Travel

> *live: Every teleport lands on the TOP surface below the marker (raycast), not at the marker itself - that is why you used to arrive inside the island or under it. Long trips jump to the sky above the destin…*

- ☑️ **🛡️ Safe Landing** — Raycast onto real ground under every teleport / NPC move / fruit pickup. Turn off for the old raw CFrame behaviour *(on by default)*
- ☑️ **🌊 Water Guard** — If you ever end up swimming or under the map, the hub lifts you back to the last solid ground you stood on *(on by default)*
- 🎚️ **🛫 Sky-Hop Height** — How high above the destination the hub jumps before dropping down *(60–600, step 20; default 240)*
- 🎚️ **📏 Sky-Hop Distance** — Trips longer than this use the sky hop (shorter ones fly straight) *(50–2000, step 50; default 250)*

### 🧍 NPCs

- 📋 **🧍 NPC** — Every quest giver / NPC in this sea
- 🔘 **⚡ Teleport To NPC**
- 🔘 **🔄 Refresh NPCs**

### ⚓ Team

- 🔘 **🏴‍☠️ Join Pirates**
- 🔘 **🔫 Join Marines**

### 🌊 Travel Between Seas

> *live: — the hub shows only what works here.*

- 🔘 **🌊 1️⃣ Travel To First Sea** — Needs to be unlocked in-game (story progress)
- 🔘 **🏝️ 2️⃣ Travel To Second Sea** — Needs Level 700 + story progress
- 🔘 **🌴 3️⃣ Travel To Third Sea** — Needs Level 1500 + story progress
---

## 🛒 Shop

### 🛒 Buy

- 📋 **🛒 Item** — Swords, guns, fighting styles, Haki
- 🔘 **💰 Buy Selected** — Stand near the correct NPC, then click
> *live: Purchases only work while standing near the matching NPC (sword dealer, fighting style teacher, item shop). The game rejects them otherwise.*

### 🎁 Codes

- 🔘 **🎁 Redeem All Codes** — Redeems every known code at once
---

## 🔧 Misc

### 🚀 Performance (no lag)

- ☑️ **🚀 FPS Boost** — Disables particles, trails, beams, shadows and water waves *(off by default)*
- ☑️ **🖼️ Low Graphics** — Also strips textures/deals — biggest FPS gain, uglier map *(off by default)*

### 🖥️ Server

- 🔘 **🌐 Server Hop** — Join a random public server
- 🔘 **🔁 Rejoin**
- 🔘 **🆔 Copy Job ID**
- ☑️ **👥 Auto Hop Empty Servers** — If the server stays at or below the player count below for 45 s, hops to a busier one *(off by default)*
- 🎚️ **👥 Min Players To Stay** — Hop when the server has this many players or fewer *(1–10, step 1; default 1)*
---

## 🛡️ Safety

### 🛡️ Item Insurance

> *live: List items you never want to lose. If one goes missing from your backpack for about 9 seconds, the hub grinds to get it back using the method below. Items are matched by name part, so Kitsune matches …*

- ☑️ **🛡️ Item Insurance** — Watch the insured items and recover any that go missing *(off by default)*
- 📋 **🔁 Recovery Method** — How to get a missing item back. Pick the one that fits where the item comes from *(default "Farm Nearest Mobs")*
- ⌨️ **➕ Add Item to Insurance** — Type an item or fruit name, then press Enter. Names can be partial
- 🔘 **🛡️ Insure Equipped Item** — Adds the tool you are holding to the insurance list
- 🔘 **🧹 Clear Insurance List** — Removes every insured item
> *live info block*

### 🚨 Staff Watch

> *live: There is no public 'admin' API in Roblox, so you list the staff's names / user IDs here (comma separated). When one joins, the hub notifies you and acts.*

- ☑️ **🚪 Auto Leave On Staff Join** — Disconnects instantly when a listed name/user joins *(off by default)*
- ☑️ **🔁 Auto Rejoin On Staff Join** — Hops to a fresh server instead of leaving (keeps farming) *(off by default)*
- ⌨️ **👤 Staff Names** — Comma separated, e.g. SomeAdmin, AnotherMod *(default "")*
- ⌨️ **🆔 Staff User IDs** — Comma separated Roblox user IDs *(default "")*

### 🕵️ Anti-Ban (human-like)

- ☑️ **🎲 Humanized Attacks** — Random ±30% attack delay + small hover wobble so the pattern is not robotic *(on by default)*
- ☑️ **🤝 Don't Attack Friends** — Bounty Hunter skips your Roblox friends *(on by default)*

### 🛡️ Safe Mode & Breaks

- ☑️ **🛡️ Safe Mode** — Caps speed (WalkSpeed 40, Fly 80, JumpPower 120), tweens instead of teleporting, slower attacks and remote calls *(on by default)*
- ☑️ **☕ Random Breaks** — Rests 45-150 s every 25-45 min of farming, like a real player (pauses the combat loops too) *(on by default)*

### 🛟 Low-HP Escape

- ☑️ **🛟 Escape When Low HP** — Below the threshold, all attacks stop and you hover high in the sky until healed, so you stop getting killed *(on by default)*
- 🎚️ **💔 Escape at HP %** — Escape when HP falls to this percent of max HP *(10–90, step 5; default 50)*
- 🎚️ **💚 Resume at HP %** — Resume farming once HP is back to this percent (never below the escape value + 10) *(50–100, step 5; default 90)*
- 🎚️ **🕊️ Escape Height** — How many studs above the escape point you hover *(100–600, step 25; default 300)*

### ⏱️ Session Safety

- ☑️ **🔄 Auto Rejoin Every X Hours** — Refreshes your session to avoid ultra-long-session flags; farming resumes automatically *(off by default)*
- 🎚️ **⏱️ Rejoin After (hours)** *(1–12, step 1; default 6)*
- ☑️ **🐌 Auto Hop On Low FPS** — If FPS stays below the limit for a minute, hop to a better server *(off by default)*
- 🎚️ **🐌 FPS Limit** *(10–60, step 5; default 25)*

### 🧠 Smart Guard (v2.4)

> *live: Three small watchdogs that fix the most common \*

- ☑️ **🧠 Anti-Stuck Re-Planning** — Cancels a frozen move and picks a fresh target instead of hovering forever *(on by default)*
- ☑️ **💀 Resume After Death** — Pauses cleanly while dead, clears ignored targets and resumes when you respawn *(on by default)*
- ☑️ **📶 Lag Guard** — Slows attacks / remote calls when ping stays above the limit (fewer dropped inputs) *(on by default)*
- 🎚️ **📶 Ping Limit (ms)** — Above this ping the hub slows down until the connection recovers *(200–1500, step 50; default 600)*
> *live: No script is 100% undetectable. Play smart: use humanized attacks, moderate speeds, an alt account, and these safety toggles.*

---

## ⚙️ Settings

### ⚙️ Farm Settings

- 🎚️ **✈️ Tween Speed** — Studs/sec used when flying to NPCs / enemies / locations *(50–1500, step 10; default 350)*

### 🌀 Tween System

- 📋 **🌀 Tween Mode** — Smooth = fly at Tween Speed. Instant = one jump (never used in Safe Mode) *(default "Smooth")*
- ☑️ **🧱 Tween Through Walls** — Your collisions are off during a tween, so walls, gates and floors don't block the trip *(on by default)*
- 🎚️ **⬆️ Tween Arc Height** — Lifts the trip over obstacles. 0 = straight line *(0–300, step 10; default 0)*
- 🎚️ **🛡️ Safe Mode Tween Cap** — Top tween speed while Safe Mode is on. Turn Safe Mode off to remove the cap *(100–1000, step 10; default 350)*
- 🔘 **⏹ Stop Movement** — Stops the current tween now (turn off farm toggles to stop it restarting)
- 🎚️ **🖱️ Attack Delay (x0.1s)** — 2 = attack every 0.2s. Lower = faster (riskier) *(1–20, step 1; default 2)*

### 🎬 Animations

- 📋 **🎬 Window Animation** — Paint Pop = the window grows out of the floating logo with a paint splash. Slide, Zoom, or Off *(default "Paint Pop")*
- 🎚️ **⏩ Animation Speed %** — 100 = normal. Higher is faster, lower is slower. Applies to the window *(50–200, step 10; default 100)*
- ☑️ **🔘 Button Press Effects** — Buttons squash when pressed and spring back. Turn off for a flat look *(on by default)*
- ☑️ **✨ Floating Button Effects** — Glowing outline, hover grow, press squash, and a spin when tapped *(on by default)*

### 🎨 UI

- 📋 **🎨 Theme** — Nebula Violet (default), Abyss Ocean, Ember Gold or the classic Darker *(default "Nebula Violet")*
- 🎚️ **🔍 UI Scale (%)** *(60–160, step 5; default 100)*
- 🔘 **🗑️ Destroy UI** — Stops Walver Hub completely (re-execute to bring it back)
> *live: Walver Hub*

---

## Notes

- **Saved config:** every control is persisted to `WalverHub/LibrarySettings.json` and restored on the next execute.
- **Master pause:** ⏸ Pause / Resume All Automation (Info → 🛡️ Protection) freezes farm, events, collector and guard without re-executing.
- **Safe Travel:** every teleport, NPC move, fruit pickup, Christmas step and Leviathan trip uses raycast landing + sky hop + water guard.
- **Window chrome:** draggable floating logo button (tap = open/close), title bar shows the sea, minimiser, Discord invite card, saved-config banner.

