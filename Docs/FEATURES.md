# Walver Hub — every GUI feature (v3.15.2)

Complete window inventory, generated from `Games/BloxFruits.luau` — the exact file the
website loadstring serves (`https://walver-hub.vercel.app/api/lua?file=main.luau`).

- **22 tabs**, **366 interactive controls** in the Third Sea (**309** in First/Second — the
  🍰 Farm Cake Mobs toggle only exists in the Third Sea), plus 89 section headers and 54 live info blocks.
- What the running hub builds: 120 toggles · 89 buttons · 83 sliders · 44 dropdowns · 30 text boxes.
- Six of those text boxes are the keybind rebinders, generated from the action table instead of
  being written out one by one — the totals above are the numbers the live window reports.
- Every control is wired to a loop or an action; the mock harness runs all callbacks plus a sweep
  that flips every boolean and numeric setting with zero loop errors (`/tmp/mock/test*.py`).
- Mock-tested only — the hub has never been run in a live Blox Fruits client.

| Tab | Toggles | Buttons | Sliders | Dropdowns | Text boxes | Sections |
|---|---|---|---|---|---|---|
| ⭐ Info | 1 | 6 | 1 | 1 | 0 | 9 |
| ⚔️ Main | 16 | 10 | 16 | 10 | 5 | 9 |
| 🎄 Christmas | 13 | 4 | 1 | 0 | 2 | 3 |
| 💥 Combat | 16 | 0 | 17 | 7 | 1 | 8 |
| 💀 Boss | 9 | 5 | 5 | 1 | 3 | 5 |
| 🏃 Player | 7 | 1 | 3 | 0 | 0 | 2 |
| 👁️ ESP | 10 | 1 | 1 | 0 | 0 | 3 |
| 🍒 Fruit | 2 | 1 | 1 | 0 | 0 | 1 |
| 🗺️ Teleport | 2 | 14 | 2 | 3 | 1 | 6 |
| 🛒 Shop | 0 | 2 | 0 | 1 | 0 | 2 |
| 🔧 Misc | 3 | 3 | 1 | 0 | 0 | 2 |
| 🛡️ Safety | 20 | 3 | 10 | 2 | 5 | 8 |
| ⚙️ Settings | 6 | 12 | 7 | 5 | 8 | 9 |
| 🍒 Sniper | 3 | 4 | 3 | 2 | 0 | 4 |
| 🌋 Events | 2 | 2 | 2 | 1 | 0 | 3 |
| 📦 Storage | 1 | 2 | 2 | 1 | 0 | 3 |
| ⛵ Boat | 1 | 4 | 1 | 1 | 0 | 3 |
| 📈 Mastery | 2 | 3 | 2 | 0 | 1 | 3 |
| 🎣 Fishing | 1 | 3 | 2 | 2 | 1 | 3 |
| 🤝 Trading | 2 | 4 | 0 | 2 | 2 | 4 |
| 📜 Quests | 1 | 2 | 2 | 2 | 1 | 3 |
| 🏴 Raids | 3 | 3 | 1 | 3 | 0 | 3 |
| **Total** | **107** | **82** | **65** | **32** | **24** | **89** |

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

### 📜 Log & Toasts

> *live info block*

- 🔘 **📋 Copy Log** — Copies the ring buffer (last N lines) to your clipboard
- 🎚️ **📜 Log Retention** — How many log lines to keep in memory *(50–1000, step 50; default 200)*
- 📋 **🔊 Log Verbosity** *(default "INFO")*
- ☑️ **💬 Toast Notifications** — Show the popup notifications (everything is always written to the log) *(on by default)*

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

### 🧲 Bring Mobs (Void style)

- 🎚️ **🧲 Bring Offset** — How far IN FRONT of you the mobs are placed *(5–30, step 1; default 8)*
- 🎚️ **👥 Max Mobs Per Pass** — Never move more than this many mobs per gather tick *(1–50, step 1; default 10)*
- 🎚️ **⏱️ Bring Throttle** — Seconds between gather passes *(0.05–0.5, step 0.05; default 0.1)*
- 🎚️ **⬆️ Bring Y Offset** — Vertical offset where mobs are placed in front of you *(0–20, step 1; default 2)*
- ☑️ **👹 Ignore Bosses When Bringing** — Bosses/anchored mobs are never teleported (Void Hub guard) *(on by default)*

---

## 🎄 Christmas


### 🎄 Christmas Event (Update 31)

> *live info block*

- ☑️ **🎄 Auto Christmas Event** — Runs the whole route below: Krampus > elves > gift boxes > chimneys > presents > shops *(off by default)*
- 🔘 **🧭 Teleport To North Pole** — Flies to the island the hub found
- 🔘 **📌 Mark North Pole Here** — Use this once if the hub cannot find the island: stand on it, then press
- 🔘 **🧹 Clear North Pole Mark**
- 🔘 **🎁 Collect Everything (one pass)** — Runs a single Christmas pass with the toggles below
> *live info block*


### 🎁 Gifts, Elves & Candy

- ☑️ **🎁 Auto Collect All Gifts (one switch)** — Turns on the Christmas route + free-fruit presents + gift boxes + drop pickups together. Candy-spending options stay OFF *(off by default)*
- ☑️ **🎁 Free Fruit Presents** — Holds the present circle at the big tree and opens any present that spawns *(on by default)*
- ☑️ **📦 Break Gift Boxes** — Fights the gift boxes scattered around the island (Candy / Ornaments / Stockings / thieves) *(on by default)*
- ☑️ **🧝 Farm Elves (Candy)** — Farms every enemy whose name matches the list below - Elves drop Candy *(on by default)*
- ⌨️ **🧝 Elf Name Parts** — Comma separated. Add names here if the event renames its mobs *(default "Elf")*
- ☑️ **👹 Fight Krampus** — Krampus needs 10 Stockings + 30 Ornaments - the hub fights it whenever it is up *(on by default)*
- ☑️ **🧺 Pick Up Drops** — Walks over Ornaments, Stockings and Candy drops *(on by default)*
- ☑️ **🏠 Santa Chimney Deliveries** — Tries the chimney route on the island houses (10-70 Candy each). Off by default because the route is timing sensitive *(off by default)*
- ⌨️ **📦 Gift Box Name Parts** — Comma separated names of the breakable boxes *(default ""Gift Box")*
- 🎚️ **🛫 Christmas Hover Height** — How high above elves / boxes / presents the hub hovers *(5–60, step 1; default 16)*

### 🛒 Shops & Gacha (spends your candy)

> *live info block*

- ☑️ **🛒 Auto Buy From Candy Shops** — Walks to Magic Elf / Greedy Elf / Santa Claws and buys the items ticked below *(off by default)*
- ☑️ **⚡ Buy 2x EXP (50 Candy)** *(on by default)*
- ☑️ **💎 Buy Fragments (50/100 Candy)** *(off by default)*
- ☑️ **🎩 Buy Elf / Santa Hat & Sleigh** — 250 / 500 / 1,000 Candy *(off by default)*
- ☑️ **🎰 Roll Winter Gacha** — Spends 250 Candy per roll. The machine allows one roll per hour *(off by default)*

---

## 💥 Combat


### ⚡ v3.12 Combat Kit — Fast Attack · Auto Ken · Aimbot

- 📋 **🔁 Kill Aura Preset** — One tap sets range, tick, hover, teleport and miss chance together: Balanced / Redz Sphere / Void Aggressive / Legit / Rage *(default "Balanced")*
- ☑️ **⚡ Fast Attack** — Swings your weapon faster than the game's own swing delay while a target is in aura range *(off by default)*
- 🎚️ **⚡ Fast Attack Rate** — Swing multiplier (1 = normal, 10 = fastest). Higher is more detectable *(1–10, step 1; default 3)*
- 📋 **⚡ Fast Attack Mode** — Hybrid = Activate then remote · Redz = Activate only · Void = weapon remote only (use this if Activate does nothing) *(default "Hybrid")*
- ☑️ **👁️ Auto Ken (Observation)** — Presses your Ken key when an enemy is close, so you do not have to watch for them *(off by default)*
- 🎚️ **👁️ Ken Range** — Studs: an enemy this close triggers Ken *(10–150, step 5; default 45)*
- 📋 **👁️ Ken Mode** — Tap = quick press each cooldown · Hold = keep the key down while an enemy is near · Ken + Dodge = also dash away *(default "Tap")*
- ✏️ **👁️ Ken Key** — The keyboard key your Ken is bound to in Blox Fruits (one letter, default K)
- 🎚️ **👁️ Ken Cooldown** — Seconds between Ken presses (too low just wastes the skill) *(0.2–5, step 0.2; default 1.2)*

### 🎯 Aimbot v2 (FOV · prediction · camera lock)

- ☑️ **🎯 Aimbot v2** — Keeps the camera on the best enemy inside the FOV circle, with velocity lead *(off by default)*
- 🎚️ **🎯 Aimbot FOV (pixels)** — Radius of the aim circle from the middle of the screen. 250 is a phone-friendly default *(50–800, step 25; default 250)*
- 🎚️ **🎯 Prediction** — How far ahead of the target's movement to aim (0 = at them, 1 = far ahead) *(0–1, step 0.05; default 0.15)*
- 🎚️ **🎯 Smoothness** — 0 = snap instantly, 0.9 = glide slowly (smoother looks less robotic) *(0–0.9, step 0.05; default 0.35)*
- 📋 **🎯 Target Part** — Head hits hardest · Torso is steadier · Nearest is whatever is closest to the camera *(default "Head")*
- ☑️ **🔒 Camera Lock** — Stays on the same target until it dies or leaves the aura range instead of jumping to the nearest *(off by default)*

### 💥 Kill Aura

- ☑️ **💥 Kill Aura** — Pulls every enemy near you into range and attacks *(off by default)*
- 🎚️ **💥 Kill Aura Range** — Studs around you that count as 'in range' *(10–300, step 5; default 40)*

### 🔫 Bounty Hunter

- ☑️ **🔫 Auto Farm Players (Bounty)** — Hunts the nearest player and fights them *(off by default)*
- 🎚️ **🛫 Hunter Height** — How high above the target player you hover *(5–60, step 1; default 12)*

### 🌀 Skills & Haki

- ☑️ **🌀 Use Skills** — Presses the selected skill keys while farming *(off by default)*
- 📋 **🎮 Skill Keys** — Which keys count as skills *(default "{ "Z"")*
- ☑️ **🥋 Auto Buso Haki** — Turns Buso Haki on automatically (needs it unlocked) *(off by default)*

### 🛰️ Hover Engine (RedzHub hover-and-kill)

- ☑️ **🛰️ Auto Hover** — Keeps you floating at the hover height while Kill Aura / farm runs - attacks land straight down *(off by default)*
- 📋 **🛰️ Hover Style** *(default "velocity lock")*
- 🎚️ **🛰️ Hover Height** — Global hover height above the ground *(0–100, step 1; default 30)*
- 🎚️ **🧲 Anti-Fall Strength** — How hard the hover corrects when you get knocked down *(0–100, step 5; default 80)*
- 📋 **🚧 Ceiling Handling** *(default "clamp")*
- ☑️ **↔️ Smooth XZ Follow** — Bleeds horizontal drift while hovering so knockback and moving platforms can't slide you off the spot *(on by default)*

### 💥 Kill Aura v2 (sphere + silent hit)

- ☑️ **🎯 Teleport To Target** — RedzHub look: float directly above each target before hitting it *(off by default)*
- 🎚️ **⏱️ Per-Enemy Hit Cooldown** — Seconds before the same enemy can be hit again *(0.2–2, step 0.05; default 0.35)*
- 🎚️ **🚀 Hits Per Second Cap** — Global cap so the aura never becomes a packet cannon *(5–50, step 1; default 20)*
- 🎚️ **🔁 Aura Tick** — Seconds between aura scans *(0.05–0.5, step 0.05; default 0.15)*
- ☑️ **👤 Aura Hits Players** — Include other players in the aura sphere (whitelist/friends still respected) *(on by default)*
- ☑️ **🛡️ Ignore Same Team** — Never hit players on your own team even when Aura Hits Players is on *(on by default)*
- ☑️ **⚡ Hit Through Combat Remotes** — Opt in to silent remote hits. Only enable if your executor's remote list matches this game version - otherwise leaves damage to the equipped weapon *(off by default)*

### 🎯 Aim & Dodge

- ☑️ **🎯 Auto Aim** — Aims the camera at the target with velocity lead *(off by default)*
- 🎚️ **🎯 Aim Lead** — How far ahead of the target's velocity to aim *(0–2, step 0.1; default 1)*
- 🎚️ **🎲 Aim Miss Chance %** — Deliberately miss this often so aim does not look robotic *(0–30, step 1; default 0)*
- ☑️ **💨 Auto Dodge** — When you take damage, dash sideways to break the combo *(off by default)*
- 🎚️ **💨 Dodge Distance** *(5–60, step 5; default 25)*
- 🎚️ **⏱️ Dodge Cooldown** *(0.5–5, step 0.5; default 1.5)*

---

## 💀 Boss


### 💀 Boss Farm

- 📋 **💀 Boss** — Pick a boss, or None to attack any known boss nearby *(default "None")*
- ☑️ **💀 Auto Boss Farm** — Farms the selected boss (or any boss in the list) *(off by default)*
- 🔘 **🔄 Refresh Bosses** — Adds bosses currently in the server to the list

### 🍰 Cake Prince Progress

- ☑️ **🍰 Farm Cake Mobs (Prince Progress)** — Kills Head Baker / Baking Staff / Cake Guard / Cookie Crafter to fill the Cake Prince spawn bar *(off by default)*
> *live info block*


### 👾 Elite / Sea Beast

- ☑️ **👾 Auto Elite Hunter** — Farms elite enemies (name contains 'Elite') *(off by default)*
- ☑️ **🐙 Auto Sea Beast** — Farms the nearest sea beast *(off by default)*
- ⌨️ **🐙 Sea Beast Filter** — Comma-separated name parts (e.g. Leviathan). Empty = any sea beast *(default "")*
- 🎚️ **🐙 Sea Beast Hover Height** — Studs above the sea beast while you attack *(10–150, step 5; default 40)*
- 🎚️ **⏱️ Sea Beast Max Fight (s)** — Skip a sea beast that takes longer than this *(60–600, step 30; default 240)*
- ☑️ **⛵ Auto Sea Event** — Farms sea event enemies (names below). Names are a best guess - check them in game *(off by default)*
- ⌨️ **⛵ Sea Event Names** — Comma-separated name parts to farm during sea events *(default ""Shark")*

### 🧟 Kill Specific Mob

- ⌨️ **🧟 Mob Name** — Any mob / boss name - partial names work (Band, Sea Sold). Searched in Enemies first, then across the map, so event mobs and bosses that spawn elsewhere work too *(default "")*
- ☑️ **🧟 Auto Kill Mob** — Farms the mob named above (teleports to its spawn) *(off by default)*

### 🐋 Leviathan Hunt (Third Sea)

> *live info block*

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
> *live info block*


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
> *live info block*


---

## 🗺️ Teleport


### 🗺️ Locations

- 📋 **🗺️ Location** — Islands / key locations in the current sea *(default "locationNames[1]")*
- 🔘 **⚡ Teleport** — Safe instant teleport: hops to the sky above the island, then drops onto its top surface (never inside it or in the sea)
- 🔘 **🕊️ Tween To Location** — Same safe landing, but you watch the flight
- 🔘 **📜 Teleport To Quest NPC** — Moves you to the NPC for your current level quest
- 🔘 **⏹ Stop Movement** — Stops the current tween now

### 🛡️ Safe Travel

> *live info block*

- ☑️ **🛡️ Safe Landing** — Raycast onto real ground under every teleport / NPC move / fruit pickup. Turn off for the old raw CFrame behaviour *(on by default)*
- ☑️ **🌊 Water Guard** — If you ever end up swimming or under the map, the hub lifts you back to the last solid ground you stood on *(on by default)*
- 🎚️ **🛫 Sky-Hop Height** — How high above the destination the hub jumps before dropping down *(60–600, step 20; default 240)*
- 🎚️ **📏 Sky-Hop Distance** — Trips longer than this use the sky hop (shorter ones fly straight) *(50–2000, step 50; default 250)*

### 🧍 NPCs

- 📋 **🧍 NPC** — Every quest giver / NPC in this sea *(default "npcNames[1]")*
- 🔘 **⚡ Teleport To NPC**
- 🔘 **🔄 Refresh NPCs**

### ⚓ Team

- 🔘 **🏴‍☠️ Join Pirates**
- 🔘 **🔫 Join Marines**

### 🌊 Travel Between Seas

> *live info block*

- 🔘 **🌊 1️⃣ Travel To First Sea** — Needs to be unlocked in-game (story progress)
- 🔘 **🏝️ 2️⃣ Travel To Second Sea** — Needs Level 700 + story progress
- 🔘 **🌴 3️⃣ Travel To Third Sea** — Needs Level 1500 + story progress

### 📍 Waypoints

- ⌨️ **📍 Waypoint Name** — Type a name, stand where you want it, then Save *(default "home")*
- 📋 **📍 Saved Waypoints** *(default "Tools.Waypoints.Names()[1]")*
- 🔘 **💾 Save Waypoint Here** — Stores your current position under the name above
- 🔘 **📍 Teleport To Waypoint**
- 🔘 **🗑️ Delete Waypoint**

---

## 🛒 Shop


### 🛒 Buy

- 📋 **🛒 Item** — Swords, guns, fighting styles, Haki *(default "selectedShopItem")*
- 🔘 **💰 Buy Selected** — Stand near the correct NPC, then click
> *live info block*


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

> *live info block*

- ☑️ **🛡️ Item Insurance** — Watch the insured items and recover any that go missing *(off by default)*
- 📋 **🔁 Recovery Method** — How to get a missing item back. Pick the one that fits where the item comes from *(default "Farm Nearest Mobs")*
- ⌨️ **➕ Add Item to Insurance** — Type an item or fruit name, then press Enter. Names can be partial
- 🔘 **🛡️ Insure Equipped Item** — Adds the tool you are holding to the insurance list
- 🔘 **🧹 Clear Insurance List** — Removes every insured item
> *live info block*


### 🚨 Staff Watch

> *live info block*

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
- ☑️ **🛡️ Survival watchdog** — Always on: HP watchdog, safe-zone snap, auto-heal, anti-death, respawn resume, item guard. Turning it off only sticks after the confirmation below. *(on by default)*
- 🎚️ **🛟 Survival escape at HP %** — Survival snaps to the safe zone (or Y+offset) at this HP percentage *(20–95, step 5; default 70)*
- 🎚️ **💚 Survival resume at HP %** — Resume combat at this HP percentage (never below escape + 5) *(50–100, step 5; default 95)*
- 🎚️ **☁️ Survival escape offset** — Studs above the character used when no safe zone is found *(100–800, step 25; default 350)*
- ☑️ **🏠 Prefer safe zone on escape** — Snap to the nearest detected safe zone instead of straight up *(on by default)*
- ☑️ **💉 Auto-heal below 60%** — Use any healing item/fruit in the bag when HP drops under 60% *(on by default)*
- ☑️ **🚫 Anti-aggro (no fighting in safe zones)** — Never start a fight inside a safe zone or while standing in one *(on by default)*
- ☑️ **♻️ Resume automation after respawn** — After a death, re-enable the features Survival paused *(on by default)*
- ☑️ **🧠 Auto-learn hit packet** — Listen for 12s to the hit remote your own M1 sends, then replay it *(on by default)*
- 🔘 **🎯 Learn hit packet now (tap M1 next)** — Starts a 10s listen window; the first hit remote you fire is saved
- 📋 **🏝️ First Sea mode** — auto = detect from place/level; on = force Sea 1 profile (hover 15-25, melee 6) *(default "auto")*
- 🎚️ **🥊 Melee engage distance** — Fallback step: stand this many studs from the target before clicking *(3–15, step 1; default 6)*
- 🎚️ **💔 Escape at HP %** — Escape when HP falls to this percent of max HP *(10–90, step 5; default 50)*
- 🎚️ **💚 Resume at HP %** — Resume farming once HP is back to this percent (never below the escape value + 10) *(50–100, step 5; default 90)*
- 🎚️ **🕊️ Escape Height** — How many studs above the escape point you hover *(100–600, step 25; default 300)*

### ⏱️ Session Safety

- ☑️ **🔄 Auto Rejoin Every X Hours** — Refreshes your session to avoid ultra-long-session flags; farming resumes automatically *(off by default)*
- 🎚️ **⏱️ Rejoin After (hours)** *(1–12, step 1; default 6)*
- ☑️ **🐌 Auto Hop On Low FPS** — If FPS stays below the limit for a minute, hop to a better server *(off by default)*
- 🎚️ **🐌 FPS Limit** *(10–60, step 5; default 25)*

### 🧠 Smart Guard (v2.4)

> *live info block*

- ☑️ **🧠 Anti-Stuck Re-Planning** — Cancels a frozen move and picks a fresh target instead of hovering forever *(on by default)*
- ☑️ **💀 Resume After Death** — Pauses cleanly while dead, clears ignored targets and resumes when you respawn *(on by default)*
- ☑️ **📶 Lag Guard** — Slows attacks / remote calls when ping stays above the limit (fewer dropped inputs) *(on by default)*
- 🎚️ **📶 Ping Limit (ms)** — Above this ping the hub slows down until the connection recovers *(200–1500, step 50; default 600)*
> *live info block*


### 🤝 Whitelist & Friends

> *live info block*

- ⌨️ **🤝 Whitelisted Names** — Comma separated player names *(default "")*
- ⌨️ **🆔 Whitelisted User IDs** — Comma separated numeric IDs (works even after a rename) *(default "")*
- ☑️ **🤝 Whitelist Roblox Friends** — Anyone on your friends list is protected automatically *(on by default)*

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

### 🎛️ Walver H7B (UI engine)

> *live info block*

- 📋 **🧩 UI Framework** — H7B (default) or the legacy window. Switching needs one re-execute to rebuild the UI *(default "H7B")*
- 📋 **🎨 H7B Theme** — Walver Dark, Light, Void, Ocean, Blood, Meow, NoLag or Legacy palette *(default "Walver Dark")*

### 🎨 UI

- 📋 **🎨 Theme** — Nebula Violet (default), Abyss Ocean, Ember Gold or the classic Darker *(default "Nebula Violet")*
- 🎚️ **🔍 UI Scale (%)** *(60–160, step 5; default 100)*
- 🔘 **🗑️ Destroy UI** — Stops Walver Hub completely (re-execute to bring it back)
> *live info block*


### 🗂️ Config v3 (profiles + clipboard)

> *live info block*

- ☑️ **💾 Auto-Save Config** — Writes config_v2.json whenever something changes (5s check) *(on by default)*
- ☑️ **🔁 Auto-Load Config On Join** — Reads config_v2.json (or the v1 file) at startup *(on by default)*
- ⌨️ **📛 Profile Name** — Name used by Save / Load / Delete below *(default "default")*
- 🔘 **💾 Save Profile** — Snapshots every setting under the profile name
- 🔘 **📂 Load Profile**
- 🔘 **🗑️ Delete Profile**
- 🔘 **📤 Export Config To Clipboard** — JSON (schema 2) copied to clipboard - paste it anywhere to back it up
- 🔘 **📥 Import Config From Clipboard** — Accepts schema 3, 2 and 1 JSON and migrates old keys; re-execute to apply everything
- 🔘 **♻️ Reset All Settings** — Restores every shipped default and clears profiles, keybinds and waypoints

### 🔎 Feature detection (Tools.Scan)

> *live info block*

- 🎚️ **⏱️ Scan Interval (s)** — How often names are re-discovered. Lower = faster self-heal, more work *(15–300, step 5; default 60)*
- 🔘 **🔄 Rescan Now** — Re-walks the game surface and refreshes every detector bucket

### ⌨️ Keybinds

> *live info block*

- ⌨️ **⌨️ Keybind boxes (one per action: Pause, KillAura, Fly, ESP, Palette, Hover)** — Type any Roblox key name; leave it empty to use the default
- 🔘 **🔄 Reset Keybinds**

### 🔎 Command Palette

- ☑️ **🔎 Command Palette Enabled** — Search any control by name and run it from one box *(off by default)*
- ⌨️ **🔎 Search Control** — Type part of a control name (e.g. 'island esp', 'hover', 'gacha') and press Run *(default "")*
- 🔘 **▶️ Run Palette Search**
- 🔘 **🔍 List Palette Matches** — Prints every control that matches the search

---

## 🍒 Sniper


### 📊 Live spawns (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Spawns** — Asks the detector for a fresh walk instead of waiting for the timer

### 🎯 Snipe

- ☑️ **🎯 Auto Snipe** — Flies to the best spawn in range and fires its prompt (respects the cooldown) *(off by default)*
- 🎚️ **📏 Snipe Range** — Ignore spawns further away than this *(100–5000, step 100; default 1000)*
- 📋 **🥇 Minimum Tier** — Only snipe this rarity or better *(default "Any")*
- 🎚️ **⏱️ Snipe Cooldown (s)** — Minimum gap between two snipes — keeps you from teleport-spamming *(1–15, step 1; default 3)*
- 🔘 **🎯 Snipe Nearest Now** — One snipe, right now, regardless of the cooldown
> *live info block*


### 🏪 Dealer stock

> *live info block*

- 🔘 **🔄 Refresh Stock** — Re-reads the stock list from whatever shop GUI is open
- ☑️ **🏪 Walk To Dealer When Tier Matches** — When the stock has a fruit at or above your tier, go to the dealer and open its prompt *(off by default)*
- ☑️ **🛒 Auto Buy From Dealer** — Fires the discovered shop remote for the best stock entry at or above your tier *(off by default)*
- 📋 **🧾 Purchase Payload** — A remote's name is discoverable, its arguments are not — pick the shape this build expects *(default "Name")*
- 🎚️ **⏱️ Buy Cooldown (s)** — Minimum gap between two purchase attempts *(2–30, step 1; default 5)*
- 🔘 **🛒 Buy Best Stock Now** — One purchase attempt, then re-reads the stock to verify it worked
> *live info block*

> *live info block*


### ⚠️ Test status

> *live info block*


---

## 🌋 Events


### 🌋 Live events (Tools.Scan)

> *live info block*

> *live info block*

- 🔘 **🔄 Rescan Events** — Forces a detector walk and re-reads the lighting state
- 🔘 **🏃 Go To Nearest Event** — Walks to the closest detected event model (lighting-only events cannot be walked to)

### 🔔 Alerts & travel

- ☑️ **🔔 Alert On Event Spawn** — Toast + log the moment a Kitsune / Meteor / Chalice / Mirage spawn is discovered *(on by default)*
- 📋 **🕯️ Event Filter** — Which events the list and alerts care about *(default "All")*
- 🎚️ **📏 Alert Range** — Ignore events further away than this *(100–5000, step 100; default 1500)*
- ☑️ **🏃 Walk To Events** — Keeps walking to the nearest event while one is in range *(off by default)*
- 🎚️ **⏱️ Travel Cooldown (s)** — Minimum gap between two automatic walks *(5–60, step 5; default 10)*
> *live info block*


### ⚠️ Test status

> *live info block*


---

## 📦 Storage


### 📦 Bag & dock (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Storage** — Re-reads the backpack and looks for the dock/storage again

### 📤 Deposit

- ☑️ **📤 Auto Store Fruit** — Keeps depositing until the bag is down to your Keep amount *(off by default)*
- 🎚️ **🎒 Keep Fruit In Bag** — How many fruit stay in the backpack (lowest rarity is stored first) *(0–20, step 1; default 3)*
- 🎚️ **⏱️ Store Cooldown (s)** — Minimum gap between two deposits *(1–15, step 1; default 2)*
- 📋 **🧾 Store Payload** — The store remote is discovered; its arguments are not — pick the shape this build expects *(default "Name")*
- 🔘 **📤 Store One Now** — One deposit, then re-reads the bag to verify it worked
> *live info block*


### ⚠️ Test status

> *live info block*


---

## ⛵ Boat


### ⛵ Boat & helm (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Boat** — Re-reads the boat state and looks for the spawn remote again
- 🔘 **⛵ Spawn Boat Now** — Fires the discovered spawn remote
- 🔘 **🕹️ Take The Helm** — Walks to the boat and fires its prompt / sits you in the seat

### 🧭 Auto sail

- ☑️ **🧭 Auto Sail** — Spawn → helm → steer to the nearest island → stop on arrival *(off by default)*
- 📋 **🧾 Spawn Payload** — The spawn remote is discovered; its arguments are not *(default "None")*
- 🎚️ **📏 Arrive Distance** — Stop and dismount when the island is this close *(10–200, step 10; default 40)*
- 🔘 **🛑 Stop Sailing** — Zeroes the throttle and steer

### ⚠️ Test status

> *live info block*


---

## 📈 Mastery


### 📈 Weapon mastery (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Mastery** — Re-reads the equipped weapon and its mastery attribute
- 🔘 **📈 Start Mastery Farm** — Hover-farms with Kill Aura + skills until the target mastery is reached
- 🔘 **🛑 Stop Mastery Farm** — Stops the farm and turns off the Kill Aura it switched on

### ⚙️ Farm settings

- ☑️ **📈 Auto Mastery** — Keeps farming while the equipped weapon is under the target *(off by default)*
- 🎚️ **🎯 Target mastery** — Stop once the equipped weapon reaches this mastery level *(10–600, step 10; default 100)*
- 🎚️ **☁️ Mastery hover height** — Studs above the ground while the mastery farm is running *(5–80, step 5; default 25)*
- ☑️ **🌀 Use skills while farming** — Fires the configured skill keys together with Kill Aura *(on by default)*
- ⌨️ **🔤 Weapon name** — Leave blank to use the equipped tool *(default "")*

### ⚠️ Test status

> *live info block*


---

## 🎣 Fishing


### 🎣 Rod, cast & reel (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Fishing** — Re-reads the rod, the fishing prompt and the cast/reel remotes
- 🔘 **🎣 Cast Once** — Equips the rod and fires one cast through the discovered path
- 🔘 **🛑 Stop Fishing** — Returns the state machine to idle

### ⚙️ Auto fishing

- ☑️ **🎣 Auto Fish** — Equip → cast → wait for the bite → minigame input → reel → repeat *(off by default)*
- 📋 **🪝 Cast Path** — Which discovered path fires the cast (prompt/click detector vs remote) *(default "Auto")*
- 📋 **🕹️ Minigame Input** — How the fishing minigame is played: screen click or the E key *(default "click")*
- 🎚️ **⏱️ Cast Timeout** — Seconds without a bite before the cast is counted and repeated *(3–30, step 1; default 8)*
- 🎚️ **🔁 Cast Repeat Delay** — Pause after a reel before the next cast *(0.5–6, step 0.5; default 1.5)*
- ⌨️ **🔤 Rod name** — Leave blank to use whatever rod the detector finds *(default "")*

### ⚠️ Test status

> *live info block*


---

## 🤝 Trading


### 🤝 Requests & security (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Trading** — Re-reads the trade window and the accept/decline/send remotes
- 🔘 **✅ Accept Now** — Fires the accept remote for the request on screen (no whitelist check)
- 🔘 **⛔ Decline Now** — Fires the decline remote for the request on screen

### ⚙️ Auto trade decisions

- ☑️ **🤝 Auto Accept (whitelisted)** — Accepts requests from whitelisted names only. Default OFF: trades move real items *(off by default)*
- ☑️ **⛔ Auto Decline (strangers)** — Declines requests from names that are not whitelisted *(off by default)*
- 📋 **⚖️ Value Guard** — off = whitelist only · equal = refuse a worse deal · profit = only take an upgrade *(default "off")*
- 📋 **🧾 Trade Payload** — The accept/decline remote is discovered; its argument shape is not *(default "None")*

### 📨 Send a request

- ⌨️ **🎯 Target player** — Username for the outgoing trade request *(default "")*
- 🔘 **📨 Send Trade Request** — Fires the discovered send-trade remote with the target name
- ⌨️ **➕ Extra whitelist** — Comma separated names that may trade with you beyond 🤝 Whitelisted Names *(default "")*

### ⚠️ Test status

> *live info block*


---

## 📜 Quests


### 📜 Chain runner (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Quests** — Re-reads the quest tracker, the bag and the turn-in remote

### ⚙️ Chain settings

- 📋 **📜 Chain** — Yama · Tushita · CDK · Godhuman · Superhuman · Special styles · Race V4 · Awakened fruit *(default "None")*
- ☑️ **📜 Auto Quest Runner** — Farm → turn in → next step for the selected chain. Never guesses an untracked quest *(off by default)*
- 📋 **🧾 Turn-in Payload** — The turn-in remote is discovered; its argument shape is not *(default "None")*
- 🎚️ **☁️ Quest farm height** — Hover height for the mob steps *(5–80, step 5; default 25)*
- 🎚️ **⏱️ Retry delay** — Seconds between turn-in / NPC attempts (never a spin loop) *(1–15, step 1; default 3)*
- ⌨️ **➕ Extra goal patterns** — Comma separated bag names that finish the selected chain (e.g. your own weapon names) *(default "")*
- 🔘 **🛑 Stop Quest Runner** — Stops the runner and turns off the farm it switched on

### ⚠️ Test status

> *live info block*


---

## 🏴 Raids


### 🏴 Raid runner (Tools.Scan)

> *live info block*

- 🔘 **🔄 Rescan Raids** — Re-reads the raid model, the boss flag, the chips and the raid remotes
- 🔘 **🏴 Enter Raid Now** — Fires the discovered enter remote once
- 🔘 **🛑 Stop Raid Runner** — Stops the runner and turns off the fight it switched on

### ⚙️ Auto raid

- ☑️ **🏴 Auto Raid** — Buy (optional) → enter → clear waves → boss → reward → repeat *(off by default)*
- 📋 **🏴 Raid Type** — Law / Pirate — used for the payload and the status line *(default "Law")*
- ☑️ **🎟️ Auto Buy Chips** — Fires the discovered chip/purchase remote when you have none *(off by default)*
- ☑️ **🔁 Repeat Raids** — Keep going after a completion (off = stop after one) *(on by default)*
- 📋 **🧾 Chip Payload** — The chip remote is discovered; its argument shape is not *(default "None")*
- 📋 **🧾 Enter Payload** — Same for the enter remote *(default "None")*
- 🎚️ **⏱️ Raid retry delay** — Seconds between buy/enter attempts (never a spin loop) *(1–20, step 1; default 4)*

### ⚠️ Test status

> *live info block*


---
