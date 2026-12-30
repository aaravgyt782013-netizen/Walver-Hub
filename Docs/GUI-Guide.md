# Walver Hub — GUI Guide: what happens when you tick each thing

This is the exact flow the script runs for every option. All loops watch a **session switch** — "Destroy UI" flips it off and *everything* stops cleanly.

---

## ▶️ What happens the moment you press Execute

1. Loader blocks double-execution within 5 seconds (debounce).
2. Queues itself to auto-re-run after teleports (server hop / rejoin keep the hub).
3. Downloads the latest script **through the website** (GitHub fallback) — this is why updates are automatic.
4. Bumps a session counter → any old copy of the hub stops its loops.
5. Loads quest data + NPC list for the current sea.
6. Builds the Settings table, starts **18 background loops** (they all sleep until you tick something).
7. Loads the UI library, opens the window, restores your **saved config from last time**.
8. Spawns the **floating logo button** (tap = open/close, drag to move) and notifies "Loaded v2.5.0!".

---

## ⭐ Info tab (first tab)

| Element | What it does |
|---|---|
| Status box | A live updater runs **every 1 second** and writes exactly what the hub is doing right now: "📜 Accepting quest…", "✈️ Flying to spawn: Bandit", "⚔️ Farming: Sea Soldier (kill 3/8)", "💥 Kill Aura: 5 enemies", "🍒 Collecting fruit: Bomb", "🌙 Idle…" |
| Player Profile | Refreshes every 1s: name, ⭐ Level, 💰 Bounty/Honor, 💎 Fragments, 🧬 Race |
| Server Info | Refreshes every 1s: 🖥️ FPS (real counter), 📶 Ping, 👥 Players/Max, ⏱️ Session uptime, executor name, 🆔 Job ID |
| Copy Loadstring / Job ID / Discord | Copies text to your clipboard |
| ⏸ Pause / Resume All Automation | Freezes every farm, event, collector and guard action (and cancels the current fly) without re-executing the hub. The 🛡️ Protection card shows "⏸ PAUSED" while it is on |
| 🛡️ Protection card | Safe Mode, Humanized, Random Breaks, Friends safe, staff auto-leave, session refresh, **automation running/paused** and **empty-server hop** state |

---

## ⚔️ Main tab

### ☑️ Auto Farm Level — *the main farming toggle*
Every time the farm loop ticks (while this is on):
1. Reads your **Level** and picks the highest quest your level allows (from the game's quest table, checked against the NPC list for your current sea).
2. If that quest isn't accepted yet: fires `AbandonQuest`, **tweens (flies) to the quest giver NPC**, fires `StartQuest`.
3. Finds a live enemy matching the quest name in `workspace.Enemies`.
   - If none alive: flies to that enemy's **spawn point** (`_WorldOrigin/EnemySpawns`) and waits for respawn.
4. **Hovers above the enemy** at Farm Height (default 15 studs), always facing it.
5. Attacks every Attack-Delay tick (see Auto Click below), presses skills if Use Skills is on.
6. When the enemy dies, the **kill counter increases** — shown live in the Info tab as (kill 3/8).
7. When the quest's required kills are reached → re-accepts the quest and keeps going. When you level up, it switches to the next quest automatically.

### ☑️ Auto Farm Nearest
Same machine, but skips quests: targets **the closest alive enemy** to you and farms it.

### ☑️ Auto Click
Used by farm / kill aura / bounty hunter. Each attack:
1. Fires the equipped tool's own `RemoteEvent:FireServer("TAP", position)` — the game's real attack packet.
2. Plus a synthetic mouse click (`mouse1click`, or `VirtualInputManager` on mobile) so M1-based weapons work.
3. Repeats every **Attack Delay** (Settings tab, default 0.2s).

### ☑️ Bring Mobs (+ Bring Distance slider)
Every farm tick: other **same-named enemies** within Bring Distance studs are teleported into a small ring around your current target — so the quest finishes in one spot.

### 🛫 Farm Height slider
How many studs above the enemy you hover (0–100). Higher = safer from melee hits.

### 🎯 Teleport To Target Enemy (button)
One-shot: finds what Auto Farm would target right now and instantly CFrames you above it.

### ⚔️ Select Tool dropdown + 🔄 Refresh Weapons
- The hub auto-equips the chosen tool every 2s while farming; if "None", it equips the first tool in your backpack.
- Refresh re-scans backpack + character and rebuilds the list.

### 🧠 Auto Stats
- **Stat dropdown + Points Per Click slider + ☑️ Auto Add Points** → every 3 seconds fires `AddPoint(StatType, Points)` until you're out of points.
- ⚡ Add Points Now → fires it once.

---

## 💥 Combat tab

### ☑️ Kill Aura (+ Range slider)
Every Attack-Delay tick while on:
1. Scans `workspace.Enemies` for anything alive within **Kill Aura Range** studs (default 40).
2. Drags them into a ring around you (this is the "magnet").
3. Equips your weapon, attacks (TAP + click) and uses skills.
4. Info tab shows "💥 Kill Aura: N enemies".

### ☑️ Auto Farm Players (Bounty Hunter)
Every tick: finds the **nearest alive player**, hovers **Hunter Height** above their head, attacks + skills. Kills give bounty/honor.

### ☑️ Use Skills + 🎮 Skill Keys picker
While farming/aura/hunting: presses each ticked key (Z/X/C/V/F) via `VirtualInputManager`, each key on a **5-second cooldown** so it mimics real skill spam.

### ☑️ Auto Buso Haki
Every 2s: if your character doesn't have Buso active, fires the `Buso` remote to turn it on. (Needs Buso unlocked in-game.)

---

## 💀 Boss tab

### 💀 Boss dropdown + ☑️ Auto Boss Farm
1. If a specific boss is selected → hunts that boss; if **"None"** → attacks the nearest boss from the known list.
2. Boss alive → farm it (same hover + attack machine).
3. Boss dead → tween to its spawn point and wait for the respawn.
4. 🔄 Refresh Bosses → scans the server for any boss-model names not in the list and adds them to the dropdown.

### ☑️ Auto Elite Hunter
Targets the nearest enemy whose name contains **"Elite"** (Elite Pirate, Elite Skeleton…) and farms it.

### ☑️ Auto Sea Beast
Finds the nearest model in `workspace.SeaBeasts` and farms it — automatically hovers a bit higher (min 25 studs) for the big ones.

### 🧟 Mob Name textbox + ☑️ Auto Kill Mob
Type **any mob / boss name — partial names work** (`Band`, `Sea Sold`, `Candy Band`). The search order is: exact name in `workspace.Enemies` → partial name in `Enemies` → partial name **anywhere in `workspace` / `Map`** (one folder level deep) among live models that have a Humanoid. That last step is what makes event mobs and bosses that spawn outside the usual folder farmable — v2.4.2. Alive → kill it; none alive → fly to its spawn point (partial name match too) and wait.

This is the "grind anything" switch: any mob in the game, plus 🍒 fruit/chest auto-collect, 🎁 Event steps and 🐋 Leviathan cover the item drops that are not on a mob.

---

## 🏃 Player tab

| When ticked | Steps the script runs |
|---|---|
| ☑️ WalkSpeed | Every 0.25s sets `Humanoid.WalkSpeed` = slider value. Untick → resets to the game default 16. **Safe Mode caps it at 40** — you get a one-time notice explaining the clamp instead of a slider that silently does nothing. |
| ☑️ JumpPower | Every 0.25s forces `UseJumpPower=true`, `JumpPower` = slider value. Untick → resets to 50. **Safe Mode caps it at 120** (with a notice). |
| ☑️ Fly | Creates BodyVelocity + BodyGyro on your root part. **WASD** = move relative to camera, **Space** = up, **Ctrl** = down, speed = slider. Untick → both removed instantly. |
| ☑️ Noclip | Every physics step sets all your character parts `CanCollide=false` — walk through walls. |
| ☑️ Infinite Jump | On every jump request mid-air: re-triggers the Jumping state — unlimited jumps. |
| ☑️ No Stun | Disables Ragdoll / FallingDown / GettingUp humanoid states — no knockback stuns. |
| ☑️ Anti AFK | (On by default) When Roblox fires the idle signal, simulates a right-click via VirtualUser — blocks the 20-minute kick. |
| 💀 Reset Character | Sets Health = 0 (unstuck button). |

---

## 👁️ ESP tab

One shared loop refreshes every **2 seconds** while any ESP is on. Each target gets a colored glow (Highlight) + a floating name tag (Billboard):

| When ticked | Highlights | Color / label |
|---|---|---|
| ☑️ Player ESP | Other players | 🔴 name + bounty + distance |
| ☑️ Enemy ESP | All enemies | 🟠 name + [HP] + distance |
| ☑️ Fruit ESP | Devil fruits on the ground | 🟢 fruit name + distance |
| ☑️ Chest ESP | Chests (`workspace.ChestModels`, plus a name fallback) | 🟡 name + distance |
| ☑️ Island ESP | Island models in `workspace`/Map, or the game's own `_WorldOrigin.Locations` markers when no model matches | 🔵 island name + distance (label floats 45 studs up) |
| ☑️ Sea Beast ESP | Sea beasts | 🩵 beast name + distance |
| ☑️ NPC ESP | Quest givers / NPCs | 🟣 NPC name + distance |

**How it works (v2.4.1):** each category is scanned nearest-first, everything beyond 📏 **ESP Render Distance** (default 1500) is skipped, and the total is hard-capped at 90 objects so ESP can never tank your FPS. Unticking removes those highlights within 2s; 🧹 Clear All ESP wipes everything instantly, and turning **all** ESP off clears the leftovers too (no stale glows).
**Island ESP** used to do nothing: it only matched a *model* in `workspace` with exactly the same name as a location. It now also walks Map/Island folders and falls back to the location markers the Teleport tab uses, so the toggle always draws labels — even on a server that names islands differently.

| Control | What it does |
|---|---|
| 📏 ESP Render Distance | 300–5000 studs. Lower = more FPS, higher = more information. |
| 📐 Distance In Labels | Adds "· 118m" to every label (default on). |
| ⭐ Rare Fruit Alert | Notifies you when a Dragon / Kitsune / Leopard / Dough / Spirit class fruit spawns anywhere in the server (8s scan, 5-minute per-fruit cooldown). |

🔆 **Fullbright** (same tab): removes fog, max brightness, forces noon — the whole map is lit up. Untick restores the original lighting values (saved at load).

---

## 🍒 Fruit tab

- ☑️ **Auto Collect Fruit** → loop: scans the map for ground fruits (cached scan every 2s), flies to the **closest** one inside the collect range, fires its ProximityPrompt/ClickDetector to pick it up, repeats.
- ☑️ **Auto Collect Chest** → same flow for `workspace.ChestModels` (with a name-based fallback if the folder is missing).
- 📏 **Auto Collect Range** (100–5000, default 800) → pickups farther than this are ignored so collecting never drags you across the map mid-quest.
- 🍒 Collect Nearest Fruit Now → one-shot version.
- **While a farm mode is running the farmer collects instead.** A nearby fruit becomes the farm loop's top-priority target (it flies there, picks it up, then goes back to the mobs) and the standalone collector stands down — the two loops used to fight over your character, which caused jitter and missed pickups.
- Works great combined: 🟢 Fruit ESP shows them, auto-collect grabs them.

---

## 🗺️ Teleport tab

- **Location dropdown** → lists every location in the current sea (`_WorldOrigin/Locations`).
- ⚡ **Teleport** → safe teleport to it. 🕊️ **Tween To Location** → same landing, but you watch the flight (Tween Speed).
- 📜 **Teleport To Quest NPC** → computes your level's quest and flies you to its giver (also uses safe landing).
- 🏴‍☠️ Join Pirates / 🔫 Join Marines → fires the `SetTeam` remote.

### 🆕 v2.5.0 additions (same tabs, new sections)

Five tabs grew new sections; nothing was removed and no default changed for the old controls.

### ⚔️ Main → 🧲 Bring Mobs (Void style)
Enable/pull radius, in-front offset, max mobs per pass, throttle, Y offset, and a boss skip. Mobs land in front of you (random spread) instead of on top of you.

### 💥 Combat → 🛰️ Hover Engine · 💥 Kill Aura v2 · 🎯 Aim & Dodge
- **Hover Engine** — Auto Hover, Hover Height, Hover Style (velocity lock / CFrame lock / platform part), Anti-Fall Strength, Ceiling Handling, Smooth XZ.
- **Kill Aura v2** — teleport-to-target, per-enemy cooldown, hits-per-second cap, aura tick, "hits players", team filter, and **⚡ Hit Through Combat Remotes** (OFF by default; turn it on only if you know your executor's remote list matches this game version).
- **Aim & Dodge** — aim lead, miss chance, dodge on damage, dodge distance/cooldown.

### 🗺️ Teleport → 📍 Waypoints
Type a name → **💾 Save Waypoint Here** → later **📍 Teleport To Waypoint**. The dropdown lists every saved waypoint and refreshes after save/delete. Trips go through the safe-landing path, so a waypoint never drops you into the sea.

### 🛡️ Safety → 🤝 Whitelist & Friends
Names, user IDs and friends are skipped by the aura, the player hunter and bring-mobs.

### ⚙️ Settings → 🗂️ Config v2 · ⌨️ Keybinds · 🔎 Command Palette
- **Config v2** — auto-save (5 s), auto-load on join, profile name + Save/Load/Delete, **Export/Import through the clipboard** as schema 2 JSON. A v1 file is migrated on first read.
- **Keybinds** — one text box per action (Pause, Kill Aura, Fly, ESP, Hover, Palette). Empty box = default.
- **Command Palette** — type part of a control name, press **▶️ Run**. **🔍 List Palette Matches** prints the matches to the console.

### ⭐ Info → 📜 Log & Toasts
The last N events (retention slider), a verbosity dropdown, **📋 Copy Log**, and a master **Toasts** toggle.

## 🛡️ Safe Travel (v2.4.2) — why you no longer drown

The old teleport put you **5 studs above the location marker**. In Blox Fruits that marker is usually inside the island mesh or out on the water beside it, so you arrived inside geometry, fell into the sea and died — and the "smooth" trip flew you across open water at sea level the whole way.

| Piece | What it does |
|---|---|
| Landing (raycast) | From 400 studs above the destination the hub casts a ray straight down and lands you on the **top surface** you can stand on. It ignores water, cliff faces, mobs and players. |
| Nearby-land fallback | No floor under the marker (floating island whose marker sits below it)? The hub looks for the closest island/land part around it and lands on **its** top surface. |
| Sky hop | Any trip longer than **📏 Sky-Hop Distance** (default 250) jumps you to **🛫 Sky-Hop Height** (default 240) *above the destination* and then descends vertically — so you never skim over the ocean. |
| Post-check | If you somehow end up 12+ studs under the landing spot, the hub puts you back on top. |
| 🌊 Water Guard | The guard loop checks you about once a second. If you are swimming or far under the last ground you stood on, it lifts you back to that ground and tells you. |

Every other travel in the hub (quest NPC, fruit/chest pickups, Christmas route, Leviathan heart delivery / Frozen Dimension / Spy, Boss-tab Go-To buttons) goes through the same engine, so the drowning fix is not limited to the Teleport tab. Turn **🛡️ Safe Landing** off to get the old raw behaviour back; turn **🌊 Water Guard** off if you swim on purpose.

---

## 🛒 Shop tab

- **Item dropdown + 💰 Buy Selected** → fires the correct remote for that item (`BuyItem` for swords/guns/accessories, dedicated remotes for fighting styles like `BuySuperhuman`/`BuyGodhuman`, `BuyHaki`, `BlackbeardReward Reroll`). You must be standing near the matching NPC — the game rejects purchases otherwise.
- 🎁 **Redeem All Codes** → downloads the code list, fires `Redeem` for each code with a 0.4s pause between (valid ones apply, expired ones are ignored by the game).

---

## 🔧 Misc tab

- ☑️ **FPS Boost** → instantly: shadows off, fog removed, water flattened, every particle/trail/beam/fire/smoke/sparkle in the map disabled, and a live hook kills **new** effects the moment they spawn. Untick → restores.
- ☑️ **Low Graphics** → everything above **plus** strips decal/texture data — biggest FPS gain, uglier map.
- 🌐 Server Hop → joins a random public server (hub auto-reloads there). 🔁 Rejoin → same server. 🆔 Copy Job ID.
- 👥 **Auto Hop Empty Servers** (off by default) + 👥 **Min Players To Stay** (1–10) → if the server stays at or below that player count for 45 seconds, the guard hops to a busier server (180s cooldown between hops). Empty servers respawn mobs slowly and nobody helps with bosses, which is the usual reason a "grind" crawls.

---

## ⚙️ Settings tab

| Setting | Effect |
|---|---|
| ✈️ Tween Speed | Studs/second for every fly movement (50–1000, default 350) |
| 🖱️ Attack Delay | Seconds ×0.1 between attacks (1–20; default 2 = 0.2s). Lower = faster, riskier |
| 🔍 UI Scale | 60–160% window size |
| 🗑️ Destroy UI | Flips the session switch → **every loop stops**, ESP cleared, fly removed, floating button + window destroyed. Re-execute to bring it back |

**Everything auto-saves**: every toggle/slider is stored under `WalverHub/LibrarySettings.json` in the executor and restored on the next execute.

---

## 🖼️ Floating logo button

- **Tap** → opens/closes the whole hub window (same as RightControl).
- **Drag** → moves anywhere on screen (a 8-pixel wiggle threshold separates tap from drag).
- Lives outside your character, so respawning doesn't remove it.
- **Hover** → the logo grows slightly. **Press** → it squashes. **Tap** → it spins.
- The glowing outline pulses. Turn the effects off in Settings → 🎬 Animations.

## 🛡️ Item insurance (v2.3.0)

Safety tab → 🛡️ Item Insurance.

| Control | What it does |
|---|---|
| 🛡️ Item Insurance (toggle) | Turns the watch on. Off by default. |
| 🔁 Recovery Method | How to get a missing item back: **Farm Nearest Mobs** (mobs drop items), **Collect Fruit** (fruit spawns in the world), or **Auto Boss** (boss drops). Pick the one that matches where the item comes from. |
| ➕ Add Item to Insurance | Type a name and press Enter. Partial names work: `Kitsune` matches `Kitsune-Kitsune`. |
| 🛡️ Insure Equipped Item | Adds the tool you are holding. |
| 🧹 Clear Insurance List | Removes every insured item. |

How it works: every 3 seconds the hub checks your backpack and held tool. An item counts as lost after 3 checks in a row without it (about 9 seconds). Respawning and dying do not count as a loss. While an item is missing, the chosen method runs until it is back. You get a notification for "missing" and for "recovered".

Limit: the recovery method has to match where the item comes from. The hub cannot buy items, craft them, or complete raids, and item names come from the tool names in your backpack.

---

## 🎬 Animations (v2.2.4)

The window opens by growing out of the floating logo with a paint splash, and closes by folding back into it. Settings → 🎬 Animations:

| Setting | What it does |
|---|---|
| 🎬 Window Animation | Paint Pop (default, grows from the logo with a splash), Slide (drops in from above), Zoom (small scale-in), or Off (instant). |
| ⏩ Animation Speed % (default 100, 50–200) | Higher is faster. Applies to the window. |
| 🔘 Button Press Effects (default on) | Buttons squash when pressed and spring back. |
| ✨ Floating Button Effects (default on) | Glowing outline, hover grow, press squash, and a spin on tap. |

Tapping the logo again during an animation reverses it right away. Open animations are checked with a mock harness only. Confirm them in Roblox.

---

## 🎄 Christmas tab (v2.4.0, one-switch collector in v2.4.2)

Sits right below ⚔️ Main. Every option is a toggle; when **🎄 Auto Christmas Event** is on the hub runs one pass every ~0.2 s and picks the highest-value step that is currently available.

| Control | What it does |
|---|---|
| 🎄 Auto Christmas Event | Master switch. If a ⚔️ Main / 💀 Boss farm mode is on, the hub tells you to turn it off (one character cannot do both). |
| 🧭 Teleport To North Pole | Flies to the island. The island is found from the game's own location list, so it works in all three seas. |
| 📌 Mark North Pole Here | Pin the island to where you stand, for servers the hub cannot detect. Kept for the session. |
| 🎁 Free Fruit Presents | Walks onto a present / the present circle and fires its prompt, otherwise hovers in the circle waiting for the drop. |
| 📦 Break Gift Boxes | Fights the scattered gift boxes. A box that does not die in 45 s is skipped for 45 s. |
| 🧝 Farm Elves (Candy) | Farms every enemy whose name contains the Elf Name Parts list. Elves drop Candy. |
| 👹 Fight Krampus | Fights Krampus whenever it is up (needs 10 Stockings + 30 Ornaments to summon in game). |
| 🧺 Pick Up Drops | Walks over Ornament / Stocking / Candy drops. Map decorations and NPCs are ignored. |
| 🏠 Santa Chimney Deliveries | Hovers over a chimney, drops into it and fires its prompt. Off by default (timing sensitive). |
| 🛒 / 🎰 Shops & Gacha | Spend Candy: 2x EXP (50), fragments (50/100), Elf Hat (250), Santa Hat (500), Sleigh (1,000), Winter Gacha (250/roll). **All off by default.** |
| Status box | Live: pole distance, candy count, which steps are on. |

Turning the master switch off stops the current fight immediately (the fight loop asks the toggle every attack).

## 🐋 Leviathan Hunt (v2.4.0)

💀 Boss tab → 🐋 Leviathan Hunt. Order the hub follows:

1. **Heart first** — if a Heart is on the water within 600 studs (and is not carried by another player), the hub harpoons it with your Beast Hunter harpoon and flies it to Tiki Outpost.
2. **Tails / segments** — attacks anything named like a Leviathan segment/tail (the head cannot be damaged before them).
3. **Head** — attacks the Leviathan head.
4. **Frozen Watcher** — walks up and fires its prompt to summon the Leviathan.
5. **Frozen Dimension** — flies into the sea event if it is up.
6. **Spy** — if 🕵️ Bribe The Spy is on *and* you have at least the fragment cap, it opens the Spy and clicks Bribe, then verifies your fragment count dropped.
7. Otherwise it tells you exactly what is missing: Third Sea, 5+ players, Danger Level 6, or the Spy/Frozen Dimension.

| Control | What it does |
|---|---|
| 🐋 Auto Leviathan Hunt | Master switch for the chain above. |
| 🕵️ Bribe The Spy | Pays the Spy only above the fragment cap (never spends below it). |
| 🚚 Auto Deliver The Heart | Harpoon + Tiki Outpost delivery. Turn this off if you only want the fight. |
| 📊 Check Leviathan Readiness | Sea, level, fragments, players, danger level, whether the boss is up. |

## 🧠 Smart Guard (v2.4.0)

🛡️ Safety → 🧠 Smart Guard.

| Control | What it does |
|---|---|
| 🧠 Anti-Stuck Re-Planning | If a farm mode is ON and the character has not moved for 4 minutes (kills count as progress), the hub cancels the frozen move, clears skipped targets and re-plans. Fires at most once per 4 minutes; after the third time it suggests a rejoin. |
| 💀 Resume After Death | Pauses cleanly while dead, clears stale targets on respawn, and tells you it is back. |
| 📶 Lag Guard | When ping stays above the limit for ~10 checks, attacks get 1.6× slower and remote calls get 2× slower until it recovers. Dropped inputs are the usual reason a farm "freezes". |

## 🛡️ Safety tab (v2.1) — the anti-ban suite

> Honest note: Roblox exposes **no public "admin/staff" API**, so "staff detection" means **you list the names / user IDs** you consider staff (e.g. server mods you know of, or anyone suspicious). Everything below is real, working behavior — no fake claims.

| When ticked | Steps the script runs |
|---|---|
| ☑️ Auto Leave On Staff Join | Every **5s** scans the player list → if any player's **name or user ID matches your Staff lists** → notification "🛡️ Staff joined: X" → 1s later `player:Kick()` disconnects you instantly. |
| ☑️ Auto Rejoin On Staff Join | Same detection, but instead of leaving it **server-hops to a fresh server** — farming continues (the loader auto-re-executes after teleport). If both toggles are on, rejoin wins (safer + keeps farm). |
| 👤 Staff Names / 🆔 Staff User IDs | Comma-separated textboxes, saved in config. Match is exact on Name *or* DisplayName, and exact on UserId. |
| ☑️ Humanized Attacks (on by default) | Every attack delay gets **random ±30% jitter** (0.2s base → 0.14–0.26s random) and your hover position gets a **random ±2 stud wobble** each tick — so the movement/click pattern doesn't look like a bot loop. |
| ☑️ Don't Attack Friends | Bounty Hunter checks `IsFriend()` for every candidate target and skips friends entirely. |
| ☑️ Auto Rejoin Every X Hours | Every 30s checks session uptime; past the slider value (default 6h) it rejoins — ultra-long sessions are a common flag; config + farm auto-resume via the loader's queue-on-teleport. |
| ☑️ Auto Hop On Low FPS + 🐌 FPS Limit | Samples real FPS every 5s; 12 low samples in a row (~1 min under your limit) → automatic Server Hop. |

## 🌊 Sea detection (v2.1)

The moment the script executes it figures out **which sea you're in**, in this order:
1. **Place ID** — Blox Fruits has one place per sea (2753915549 / 4442272183 / 7449423635) — exact.
2. **`workspace.LEVEL_CAP` attribute** (700 / 1500 / 2800) — exact fallback.
3. **Your level** (≥1500 → Sea 3, ≥700 → Sea 2, else Sea 1) — last resort.

Then the hub adapts like Redz/Void hub:
- **Boss dropdown** only lists bosses that exist in your sea (Sea 1: Gorilla King → Ice Admiral, Sea 2: Diamond → Tide Keeper, Sea 3: Stone → Blackbeard — names mined from the game's own module).
- **🍰 Farm Cake Mobs** appears only in Sea 3 (kills Head Baker / Baking Staff / Cake Guard / Cookie Crafter to fill the Cake Prince spawn bar).
- **Teleport tab** always showed your sea's locations (they're read live from `_WorldOrigin/Locations`), plus 🌊 **Travel Between Seas** buttons using the game's real `TravelMain` / `TravelDressrosa` / `TravelZou` remotes.
- Sea is shown in the **window title bar**, Info tab, load notification and status line.

## 🆕 Other v2.1 additions

- **Auto Boss Farm "None" mode is now universal**: finds the nearest enemy the game itself flags `IsBoss`/`RaidBoss` — works for raid bosses (Cake Prince, Dough King, Soul Reaper, rip_indra…) without any name list.
- **🧍 Teleport To Any NPC** (Teleport tab): dropdown of every NPC in the sea + refresh button.
- **Reset Stats** button in Shop (`BlackbeardReward Refund`).

## 🆕 v2.2 additions

| Setting | What it does |
|---|---|
| 🛡️ Safe Mode (Safety tab, on by default) | Caps WalkSpeed at 40, Fly at 80 and JumpPower at 120. Teleports become smooth tweens. Attacks and remote calls are paced to a human rhythm. Turn it off for maximum speed, at higher risk. |
| ☕ Random Breaks (Safety tab, on by default) | Rests 45–150 s every 25–45 minutes of farming. The Info tab shows a countdown to the next break. |
| 🎨 Theme (Settings tab) | Nebula Violet (default), Abyss Ocean, Ember Gold, or the classic Darker. Your choice is saved. |
| 📊 This session / 🛡️ Protection (Info tab) | Live kills, quests done, levels and bounty gained, plus which safety features are on. |
| 🛟 Escape When Low HP (Safety tab, on by default) | When HP falls to the escape percent, all attacks, skills and kill aura stop and you hover high in the sky until HP is back to the resume percent. Your character is not attacked from the ground while it heals. |
| 💔 Escape at HP % (Safety tab, default 50, 10–90) | The HP percent that starts the escape. |
| 💚 Resume at HP % (Safety tab, default 90, 50–100) | The HP percent that ends the escape. It is never lower than the escape percent + 10. |
| 🕊️ Escape Height (Safety tab, default 300, 100–600) | How many studs above the escape point to hover. |
| 🚢 Travel To Sea (Teleport tab) | Asks the server to move you to another sea. If the server refuses, the hub says so and retries once. Check the level and story requirements listed on the button. |
| 🩺 Escape status (Info tab, Diagnostics) | Shows whether the escape is active and the HP percent it starts at. |
| 🌀 Tween Mode (Settings tab, default Smooth) | Smooth flies at Tween Speed. Instant jumps in one step. Instant is never used while Safe Mode is on. |
| 🧱 Tween Through Walls (Settings tab, on by default) | Your collisions are off for the length of a trip, then restored. Walls, gates and floors don't stop you. |
| ⬆️ Tween Arc Height (Settings tab, default 0, 0–300) | Lifts the middle of a trip so it clears obstacles. 0 is a straight line. |
| 🛡️ Safe Mode Tween Cap (Settings tab, default 350, 100–1000) | The top tween speed while Safe Mode is on. Turn Safe Mode off to remove the cap. |
| ✈️ Tween Speed (Settings tab, now up to 1500) | Studs per second for every trip. |
| ⏹ Stop Movement (Settings and Teleport tabs) | Stops the current trip now. Turn off farm toggles to stop it restarting. |
| 🐙 Sea Beast Filter (Boss tab) | Comma-separated name parts, e.g. `Leviathan`. Empty means any sea beast. |
| 🐙 Sea Beast Hover Height (Boss tab, default 40, 10–150) | Studs above a sea beast while you attack. |
| ⏱️ Sea Beast Max Fight (Boss tab, default 240 s, 60–600) | Skips a sea beast that takes longer than this. |
| ⛵ Auto Sea Event + Sea Event Names (Boss tab) | Farms sea event enemies whose names contain any listed part. The default names are a guess. Check them in game. |

