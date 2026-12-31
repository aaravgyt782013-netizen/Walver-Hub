# Walver Hub

- **Walver Hub** is a free, keyless Blox Fruits automation script (works in **Delta Executor** and other executors — PC & mobile).
- **Website:** https://walver-hub.vercel.app — like nolag.wtf: one loadstring, always the latest version, auto-updates on every change.
- **Discord:** https://dc.gg/walvers
- Blox Fruits only (Meme Sea support removed).

## Loadstring (Delta / any executor)

**Website loadstring (recommended — auto-updates):**

```lua
loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))()
```

**GitHub loadstring (backup):**

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aaravgyt782013-netizen/Walver-Hub/refs/heads/main/main.luau"))()
```

Both always run the latest version: the website proxies GitHub `main` live, and the loader falls back to GitHub automatically if the site is down.

**Single-file build (everything inlined — use this if a tab ever fails to load):**

```lua
loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=WalverHub.bundle.luau"))()
```

or the whole script as one file you can read/paste:
`https://raw.githubusercontent.com/aaravgyt782013-netizen/Walver-Hub/refs/heads/main/WalverHub.bundle.luau`

The bundle inlines the H7B UI framework, the hit engine, the survival guard, the icons and the quest
data, so there is nothing left to download before the window can build — one successful fetch is a
complete hub. It is generated from the same sources (`python3 Tools/bundle.py`, verified by
`Tests/harness/test_bundle.lua`), so it is the same hub, just self-contained.

### Optional settings

```lua
local Settings = {
  JoinTeam = "Pirates"; -- Pirates / Marines (auto-join on load)
}

loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))(Settings)
```

## What's new in v3.15.4 — 🧩 a single-file build (nothing left to fail loading)

Every "window opens, no toggles" report so far has been a **load** problem, not a feature problem: the
hub is a loader plus modules, and each module is another download that can fail or come back stale.
One of those modules *is* the UI framework — if `Library/H7B.luau` does not arrive, there is no window
at all.

`WalverHub.bundle.luau` (~752 KB) inlines **the hub + H7B + Hit + Survival + icons + quest/guide data**
into one file with an internal `fetcher`, so the hub's existing loader logic is satisfied from memory:
**zero module downloads, zero stale caches**. The harness boots the bundle headless and compares it
with the modular build — same 22 tabs, same 366 controls, same zero errors (`bundle` suite, 19 checks).

```lua
loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=WalverHub.bundle.luau"))()
```

## What's new in v3.15.3 — every tab on the rail before its body runs

v3.15.2 removed the blocker that was parking the boot inside the Info tab. This release removes the
*consequence* of any future one: **the rail is built first, the controls come after**.

1. **`Window:Prebuild`** puts all 21 remaining tab buttons (and their pages) on the rail right after
   the Info page is drawn. The existing build code then fills them in by name — `MakeTab` returns the
   tab that already exists, so **not one line of the feature code changed** and nothing is created
   twice. If a section ever throws, you lose that tab's controls, not the other twenty.
2. **An unfinished tab says so.** If a rail entry never receives a single control, opening it shows
   `⚠️ This tab did not finish building…` plus the 🔧 Repair UI hint, and the failure is recorded in
   `Tools.Library.Errors` — instead of an empty pane.
3. **Page scrolling can no longer hide the controls.** `H7B.FitCanvas` sizes a page's `CanvasSize`
   from its measured content when the client ignores `AutomaticCanvasSize` (that is exactly how a
   ScrollingFrame ends up "blank" with everything below the first screen unreachable).
4. **Waits stay bounded.** Every `WaitForChild` in the hub carries a timeout (the single one is
   `ReplicatedStorage:WaitForChild("Remotes", 15)`), and a test now fails if an unbounded one is
   ever added. `RunService.Heartbeat:Wait()` / `RenderStepped:Wait()` are the only other waits, all
   inside their own threads.

## What's new in v3.15.2 — 🩺 the window can no longer come up half-built

Your screenshot showed the real bug: the header and the ⭐ Info tab on screen, an empty page, and a
status strip reading **`0 modules · 0 controls`** — the boot had stopped **inside the Info tab**, so
the other 21 tabs were never created. Two things were wrong, and both are fixed:

1. **The hub downloaded the banner image while it was building the tabs.** `game:HttpGet` on the boot
   thread has no timeout: one slow answer (a serverless cold start, a blocked host, a dead CDN) parks
   the whole build forever. That is the screenshot. Images are now **cache-first** (`Tools.Assets`):
   the boot path reads the on-disk copy or nothing at all, and every download runs on a **worker
   thread** that fills the picture in whenever (if ever) it arrives. The boot path makes **zero HTTP
   calls** — there is a test that fails if anyone adds one back.
2. **The Info page is drawn before the other 21 tabs are built**, so even a failure in a later tab
   now leaves a working page with the diagnostics and the 🔧 Repair button instead of a blank pane.

### The window now tells you where it is

The status strip shows the build as it happens — `… · 366 controls · ⏳ tab 🏴 Raids` — and a
**watchdog** turns a six-second silence into `⚠️ boot stuck at tab 🏴 Raids` plus a toast, instead of
a window that looks frozen. Every tab creation also stamps `Tools.Boot.Marks`, and the diagnostics
report (📋 Copy Diagnostics Report) now carries `Boot:` and `Images:` lines. If it ever stops again,
one screenshot names the exact step.

The website's own endpoints were hardened the same way: `/api/logo` and `/api/lua` now **time out in
2.5 s / 6 s** (with a CDN fallback and short negative caching) instead of holding a client's request
open until the platform kills it.

## What's new in v3.15.1 — 🩺 crash / freeze hardening (read this if it "gets stuck")

You said running it can crash the client or make the game freeze. I went looking for real causes and
found several, all of them things the v3.12–v3.15 features were doing every tick:

1. **The aimbot was walking the whole workspace 33 times a second.** Every combat loop (`Kill Aura`,
   `Fast Attack`, `Auto Ken`, `Aimbot`) asked "who is around me?" independently, and `Enumerate` rebuilt
   that list from the workspace each time. There is now **one shared, cached scan**
   (`Tools.Hit.Cache`, `Tools.Combat.Scan`, 0.3 s TTL — 0.9 s when the client is struggling). On a
   phone this alone is the difference between smooth and "stuck".
2. **Fast Attack could be driven to 0.045 s** — 22 activations a second, which the client can only
   queue. There is now a **hard floor of 0.07 s** (~14 swings/s at 10×), doubled when the guard says
   the client is behind.
3. **The effect purge called `workspace:GetDescendants()`** — on a full Blox Fruits map that builds a
   50 000-entry array in one frame: a freeze by itself. It is now a **bounded queue** (1 200 objects
   per pass, 400 when slow) that remembers where it stopped.
4. **The Sea Lair loop scanned 6 000 nodes every 1.5 s** even when you were nowhere near the lair. It
   now travels first and only searches when it is plausibly there, with island lookups **cached for
   20 s**.
5. **New 🩺 performance guard**: if frames take 3× longer than requested four checks in a row, the hub
   marks itself throttled, slows the combat scans, the aimbot tick and the purge, and — after 20 s of
   that — **switches off the expensive optional features** (`Purge Effects`, `Aimbot`, `Fast Attack`,
   `Sea Lair`, `Auto Saber`, `Race machine`) with a toast naming them. It never touches your farm, ESP
   or safety modules.
6. **Stall recording**: a single frame gap over 3 s is logged with the status text at that moment
   (`Stalls` in `Tools.Perf`, plus a **🩺 Performance** line on ⭐ Info: `frame 0.02s · scans 812 ·
   purged 4 800 · stalls 0 · ok`). If it ever freezes again, that line and the log entry tell us which
   feature was running.

**If it still stutters:** open ⭐ Info → 🩺 Performance and tell me the numbers; or press the pause
hotkey, which stops every loop at once.

## What's new in v3.15.0 — 🌊 Sea Lairs + the guided machines get their steps

The three items that were left are now in the build. Two of them were *information* gaps, so they ship
as machines with the steps written down and editable, not as guesses dressed up as facts.

- **🌊 Sea Lairs** (6 new controls): pick Hydra Island · Kitsune Island · Frozen Dimension · Prehistoric
  Island · Haunted Ship · Cursed Ship · Castle on the Sea. The loop travels to the lair, finds its mobs
  inside `Lair Radius`, turns Kill Aura on if it is off, hovers `Lair Height` above the target, and
  after the mobs stop appearing it reports `cleared` and waits `Lair Respawn Wait` before going back.
  **🌊 Go To Lair Now** does one jump immediately. Each lair is an entry in `Tools.Lair.Targets`
  (island + mob keyword) so a renamed island is a one-line edit.
- **🗡️ Auto Saber** is now **step driven**: *travel → NPC → fight → confirm*, and each step advances
  **by itself** when its action succeeds (the NPC step advances when the prompt/dialogue was used; the
  fight step advances when nothing left to fight; the reward step sends you back to the NPC if no Saber
  is in the bag). **✅ Saber: Next Step** and **🗺️ Saber: Where am I?** are there when a version differs.
- **🏃 Race V2–V4** gains **🏃 Race Auto-Advance**: the moment the client exposes your new race
  (attribute `Race` / `RaceV2`-`V4` / leaderstats `Race`), the machine stops and resets the checklist
  and says so. Until then the checklist is driven by **✅ Next Step**.

Backlog is now **empty**: 0 features from Redz / Ajjan / Void / NoLag are missing, 3 of them are
guided-with-configurable-steps by design.

## What's new in v3.14.0 — 🧰 utility parity: store fruit, buy haki/styles, Auto Saber, Race machine

The last of the three parity releases. 15 new controls on ⚔️ Main.

- **📦 Auto Store Fruit** with a **mode**: `Keep N` (old behaviour — keeps your N most valuable),
  `Store all` (dumps everything) and `Keep favourites` (only the fruits you list survive, default
  `Dragon, Leopard, Kitsune, Dough, Venom`). The storage loop itself now asks the mode *which* fruits
  count as excess, so the two can never disagree.
- **🥋 Auto Buy Haki** — Buso / Ken / Geppo / Soru / All, and **🥋 Auto Buy Style** — Black Leg, Fishman
  Karate, Superhuman, Death Step, Sharkman Karate, Dragon Talon, Electric Claw, Godhuman. Both go
  through the community-known `CommF_` calls, retry every 10 s, and **never buy below your money
  floor** (default 500k, 0 = off). A UI callback cannot yield, so a purchase from a button is queued
  onto a coroutine instead of throwing "attempt to yield".
- **🗡️ Auto Saber** — travels to the Saber island, talks to the NPC (fires its prompt **and** clicks the
  dialogue), keeps the aura on for the fight, and stops the moment a Saber is in your bag. Island and
  NPC are text boxes, so a different game version is a two-word edit, not a new release.
- **🏃 Race Awakening machine (V2 / V3 / V4)** — a checklist per race: travel to the island you name,
  use the NPC you name, and **✅ Race: Next Step** advances when the step is actually done. It is
  explicitly a guide with automation attached — I do not know your version's exact ritual, and I refuse
  to invent one.

New suite **`Tests/harness/test_utility.lua`** (28 checks): the three store modes, the haki/style tables
and their remote calls, the money floor blocking and then allowing a purchase, the Saber machine
reporting *why* it cannot travel and stopping when the reward exists, and the race checklist advancing,
wrapping and refusing to run without an island/NPC.

Backlog left: **1** (Sea Lairs — needs the island walk-through from you).

## What's new in v3.13.0 — 🌾 farm parity: modes, Fast Level, Endless, gacha, hop presets, black screen

Fifteen new controls at the top of ⚔️ Main:

- **🎯 Farm Mode** — one dropdown for what you farm: **Level · Chest · Fruit · Boss · Nearest ·
  Chest + Fruit**. It sets the underlying modules exactly (everything else stops), so you cannot end up
  with a chest farm and a boss farm fighting over your character. **Chest + Fruit** is the single-pass
  mode: the collect loop empties fruit spawns and then chests in the same sweep.
- **📈 Fast Level** — the Ajjan behaviour: quest-farms, spends a stat point on every pass, and stops
  itself at the level cap you set (default 2600, 0 = never stop).
- **🔁 Endless** — re-arms raids (`RaidsRepeat`), the quest chain and your farm mode when a death,
  respawn or sea change turns them off. One switch instead of five.
- **🧲 Bring Height / Bring Max Mobs** — the Void-style bring now has both sliders (height 0–30, count
  1–30) next to the existing radius.
- **🎲 Auto Gacha** — rolls through the `Cousin` remote first and falls back to the NPC's own menu;
  money floor (default 100k, skipped when the game hides your money), cooldown, roll limit, and a
  **Roll Once** button.
- **🌐 Hop Preset + Hop With Preset** — Lowest players / Highest players / Newest / Random, applied to
  the live public-server list instead of a random pick. ("Newest" uses the highest instance id — the
  server list exposes no creation time; that is stated rather than faked.)
- **🖥️ Black Screen** and **🧹 Purge Effects** — the NoLag pair: a black overlay so the GPU only draws
  the hub, and particle/beam/trail disabling in passes.

New suite **`Tests/harness/test_farm.lua`** (37 checks) covers every mode, the level cap switching
itself off, Endless re-arming, gacha invoke + money floor + cooldown + roll limit, hop server choice
per preset, black-screen lifetime and purge gating. Harness gained recorded `InvokeServer`,
`Teleport`/`TeleportToPlaceInstance`, real `SetAttribute`/`GetAttribute` and a faithful
`ReplicatedStorage.Remotes.CommF_`.

Backlog left: **4** items (Auto Store Fruit, Auto Saber, Race Awakening, auto-buy Haki/styles) → v3.14.

## What's new in v3.12.0 — ⚔️ combat parity: Fast Attack, Auto Ken, Aimbot v2, aura presets

The first of the three parity releases you asked for. Every block takes the approach that the hub
that does it best uses, instead of one compromise implementation:

- **⚡ Fast Attack** — swings your weapon faster than the game's own delay while a target is in range.
  Rate **1–10×** and three modes: **Hybrid** (Activate, remote only if Activate throws — our default),
  **Redz** (Activate at a multiple of the swing delay, fewest packets) and **Void** (the weapon's own
  TAP remote, for clients where `Activate` is gated).
- **👁️ Auto Ken (Observation)** — presses your Ken key when an enemy is inside the range you set.
  Modes **Tap** / **Hold** / **Ken + Dodge**, a **Ken Key** box (whatever your Blox Fruits bind is),
  range and cooldown sliders. Every press is released — no stuck keys.
- **🎯 Aimbot v2** — **FOV in pixels** (with an angle fallback when the camera cannot project),
  **prediction** (velocity lead), **smoothing**, **target part** (Head / Torso / Nearest) and
  **🔒 Camera Lock** so it does not hop between targets. Streamed-out parts are ignored, not aimed at.
- **💥 Kill Aura presets** — one dropdown applies a whole style: **Balanced** (our defaults),
  **Redz Sphere** (120 studs, hover), **Void Aggressive** (200 studs, teleport-to-target),
  **Legit** (45 studs, slow, deliberate misses) and **Rage** (300 studs, fastest, highest risk). The
  sliders move with the preset, so the window never lies about the current values.
- **Every dropdown now shows its name.** A dropdown row used to render only its current value, so the
  Combat tab had rows reading "Balanced", "Hybrid", "Tap" with nothing saying what they set. Named
  dropdowns are now two-line: title in muted grey, value underneath.

New suite: **`Tests/harness/test_combat.lua`** (30 checks) — it taps the real rows, proves Fast Attack
swings only while on, proves every Ken press is released and respects the cooldown, proves the aimbot
moves the camera, locks a target, respects the FOV gate and releases the lock. Backlog left: **13**
items (`Docs/REDZ-PARITY.md`) → v3.13 farm, v3.14 utility.

## What's new in v3.11.5 — 🎨 your logo, drawn into the UI

The floating button now **is** the Walver mark (violet rounded square, white four-point star, two
violet eyes) instead of a letter:

- **Real image first.** `Assets/Logo.png` (already in the repo) is fetched through the new
  `https://walver-hub.vercel.app/api/logo` proxy — the same host as the loader, which is known to
  answer — then falls back to the GitHub raw URL, then to a file cached by an earlier execute. Every
  candidate is **PNG-signature checked** before it is written, so a proxy error page can no longer be
  saved as an "image".
- **Drawn replica if the executor cannot render custom assets.** The mark is built from frames
  (two white capsules = the star, two violet eyes) with the same colours, so the logo looks right even
  on executors without `getcustomasset`. The drawn layer hides itself automatically when the real
  image loads.
- **Settings → 🖼️ Logo asset id** still overrides everything if you upload your own asset.

Feature parity: `Docs/REDZ-PARITY.md` now also carries **Ajjan's Hub** (Auto Candy, Chimney, Fast
Level, Sea Events, Auto Chest, Sea Lairs …) and **Void Hub / NoLag** tables, so you can see exactly
what is left — the ❌ rows are the next three releases (v3.12 combat → v3.13 farm → v3.14 utility).

## What's new in v3.11.4 — 🩹 no more client freeze + a Redz-style look + the parity map

- **The freeze had a cause: the auto-learn hook.** `Settings.AutoLearn` defaulted to **on**, which
  installed a `__namecall` hook and then ran `getnamecallmethod()`, `select("#", …)` and `{…}` on
  **every remote call in the game, forever** — the listen window was 12 s but the handler was never
  removed. On a phone that is client-wide stutter, and it looks exactly like "the game is stuck and no
  tap does anything". Now: the handler exits on a single comparison when the window is closed, it
  **uninstalls itself** when the window ends, and auto-learn ships **off** (`⚔️ Combat` has the
  one-tap learn button when you need the exact packet).
- **Emergency panel.** If the window cannot be shown (container refused, client wiped it), a raw
  instance panel appears after 10 s with the reason and three buttons — **SHOW WINDOW**, **REDRAW**,
  **RELOAD** — and removes itself once the real window is healthy. You can never be left with a dead
  logo again.
- **Console handle:** `getgenv().Walver` exposes `UI.Repair()`, `Scan.MissCount`, `Diag.Errors`,
  `Settings` — so any remaining problem can be diagnosed from the executor console.
- **Look:** new **Redz Violet** palette (near-black glass, vivid violet accent) is now the default;
  Walver Dark and the other 8 presets are still one dropdown away.
- **Logo:** Settings → 🖼️ **Logo asset id** — paste `rbxassetid://…` and the floating button uses real
  art (falling back to the drawn **W** if the asset does not load). A downloaded PNG needs
  `getcustomasset`, which not every executor has; an uploaded id always works.
- **📊 `Docs/REDZ-PARITY.md`**: the full diff you asked for — what we have that Redz's public list does
  not, what Redz has that we lack (the ⚡Fast Attack / 👁️Auto Ken / 🗡️Auto Saber backlog), and what is
  shared. Send Redz tab screenshots or scripts and I will match them exactly.

Suites: **6** (`ui`, `hostile`, `mount`, `safety`, `clickall`, `soak`) — `python3 Tests/harness/runner.py`.

## What's new in v3.11.3 — 🩹 "only the W logo shows, nothing opens" (root cause found)

Your screenshot (game running, purple **W** logo, no window at all) was reproduced in the harness and
the cause is now fixed:

- **The UI was mounted in a container that refused it.** `Mount()` only ever tried `CoreGui`. On
  clients where writing a ScreenGui into CoreGui is blocked, the write was caught by a `pcall`, the
  ScreenGui was left with `Parent = nil`, and the hub happily kept going: 22 tabs built, logo created
  (it *does* try `gethui()`), window frame parented to nothing. Result: logo visible, window
  invisible, logo taps do nothing — exactly what you saw.
- **Fix:** mounting now walks `gethui()` → `CoreGui` → `PlayerGui`, and **verifies** each write by
  reading `Parent` back. `MakeWindow` refuses to return an orphaned window, and `H7B:EnsureMount()`
  re-mounts a ScreenGui whose parent disappeared.
- **Watchdog:** the 1 Hz loop now also re-mounts the container, re-parents the window frame and
  forces it visible (unless you hid it) — a client-side UI wipe can no longer leave you with a dead
  logo.
- **Proven both ways:** under a protected CoreGui, the v3.11.2 build fails the new `mount` suite
  (`window frame exists: FAIL`, no window at all); v3.11.3 passes 11/11 with the window mounted in
  `gethui()` and 22 tabs on it.

Suites now: **5 pass** — `ui` 16, `hostile` 11, `mount` 11, `clickall` 310 taps / 0 failures, `soak`
106 toggles / 0 errors.

## What's new in v3.11.2 — 🩹 UI robustness (found with a real harness, not guesses)

The v3.11.1 notes were written from reading source. This release was written from **evidence**: the
repository now ships a headless harness (`Tests/harness/`) that boots the real hub inside a
Roblox-environment stub and *clicks it* — every tab, every control, the logo toggle, and a
hostile-client mode that rejects properties the way old executors do.

Bugs the harness actually caught and this release fixes:

- **Hiding the window did nothing.** `Window.Main` was never assigned in H7B, so `Minimize()` (logo
  tap, close button, keybind) silently no-op'd — "I can't toggle the menu off and on". Fixed by
  wiring `Main` to the window frame; `Minimize()` now also falls back to `Root` and returns state.
- **Taps that never fire `Activated`.** Mobile/executor stacks can deliver only `InputEnded` /
  `TouchTap`. Every interactive row now goes through `H7B.BindTap` (Activated + MouseButton1Click +
  TouchTap + pointer release, 250 ms debounce), so one tap can neither be lost nor double-toggle.
- **The whole rail could vanish.** If a client rejects `AutomaticCanvasSize` / `ScrollBarThickness`,
  creating the ScrollingFrame fails, every tab button is created with a nil parent, and the UI is
  empty. Rail and every page now degrade: ScrollingFrame → ScrollingFrame without scroll props →
  plain Frame.
- **An invisible logo locked the UI away.** The logo was an `ImageButton` with a downloaded custom
  asset and a transparent background: if the asset failed to render, the button was invisible and
  the only way back into the UI was gone. The button is now always a visible TextButton `W`, with the
  image as an optional overlay, and it answers to four input paths.
- **A throwing tween could leave every page hidden.** `Window:Select` used to run visibility, colour
  tweens and rendering in one pass; one failure stopped the rest. It now sets page visibility and
  renders first, then does cosmetics, each isolated.
- **Recovery without re-executing:** ⭐ Info → **🔧 Repair UI** redraws the open tab, the 1 Hz
  watchdog re-selects a hidden page by itself, and **RightShift** toggles the window from the
  keyboard.

Harness result for this build: **4 suites pass** — 16 UI checks, 11 hostile-client checks, **310
controls tapped across 22 tabs with 0 failures**, and a 60 s soak with **106 toggles on and no
errors**. That is a mock harness, not a live client: see `Tests/README.md` for exactly what it can and
cannot prove.

## What's new in v3.11.1 — 🩹 the blank-window fix

Live report: window opened on First Sea but the content pane stayed empty, and nothing responded.
Three real causes, all fixed:

- **Nothing selected a tab.** `Tab:Render` only ran from `Window:Select`, so the pane stayed blank
  until you clicked a tab by hand. Boot now selects **⭐ Info** itself (`Tools.Boot.Select`).
- **Rescan storm.** Every `Tools.Scan.GetRemote` miss triggered a full 25 000-node rescan; the 1 Hz
  status text asks for remote names that do not exist on a starter profile, so the client rescanned
  continuously and the UI froze. Misses are now negatively cached for 10 s and may trigger at most
  **one rescan per 5 s**, shared by all callers (`Tools.Scan.MissCache`, `MissCooldown`).
- **Swallowed errors.** The boot `pcall` and `Window:Select`'s render `pcall` discarded their errors.
  Boot failures now raise a toast + `Diag.Errors` entry, a failing control draws a red
  `⚠️ Tab / kind name: <error>` row *in place* while the rest of the tab keeps working, and
  **⭐ Info → 🐞 Diagnostics** lists boot result, open tab, UI render errors, rescan counts and
  `0 modules` (the strip counter is now wired to the live toggle count instead of hard 0).

Status strip also stops lying about modules and every tab now reports its own render health.
Parse-checked (`load()`); **no mock harness exists in this sandbox**, so this release is
**not** mock-suite verified — see `Tests/v3.11.1-Boot-Fix.md` for the exact claim.

## What's new in v3.11.0 — 🏴 Raids (tab 9 of 9 — the brief is complete)

- **New tab: 🏴 Raids** (own `Supervise` slot `"Raids"`, 0.25 s tick): the full loop
  `buy chips → enter → waves → boss → completion → repeat`, read through `Tools.Scan.GetRaidState()`.
- **🏴 Raid Type** (Law / Pirate) feeds the payload; 🎟️ Auto Buy Chips fires the discovered chip remote
  only when you have none; 🔁 Repeat Raids decides whether it goes again after a completion.
- **Honest about what a client cannot see**: the wave counter and the reward pickup are **not** readable, so
  the tab never prints invented numbers — the phase advances on the boss/enemy state and a raid counts as
  complete when the raid model disappears, with a toast reminding you to grab the chest.
- **Scoped stop**: 🛑 Stop turns off the Kill Aura / skills it switched on and leaves your own settings alone.
- 🟥 **EXPERIMENTAL** on waves & reward (as above). Live check: enter a Law raid by hand with the runner on
  and watch `entering → waves → boss → idle` plus the completion counter.
- 10 new controls (310 total, **22 tabs**). Suite `test35`: **32/32, `fails: 0`** (`Tests/v3.11.0-Raids.md`).

## What's new in v3.10.0 — 📜 Quests (tab 8 of the finalization brief, 8 chains)

- **New tab: 📜 Quests** (own `Supervise` slot `"Quests"`, 0.25 s tick) with **one state machine for all
  eight chains**: Yama · Tushita · Cursed Dual Katana · Godhuman · Superhuman · Special styles · Race V4 ·
  Awakened fruit.
- **Chains are goal descriptors, not hardcoded internals**: each chain names the weapon/style/fruit that
  ends it plus the NPC words that belong to it. The *steps* come from the live quest tracker
  (`Defeat <mob> n/m`) and the bag, never from invented remotes.
- **Order per chain**: goal in bag → `✅ done` (skip-completed, no farming) · quest `n/n` → 📤 turn-in ·
  quest `0/n` → ⚔️ hover-farm at ☁️ Quest farm height · boss-named mob → switches 💀 Auto Boss Farm on
  instead of hovering.
- **No guessing**: with no tracked quest the runner says `no quest tracked — start the chain at its NPC,
  then this runner takes over` rather than firing at a random NPC; ⏱️ Retry delay bounds every attempt.
- **Scoped stop**: 🛑 Stop turns the aura/boss farm off **only** if the runner turned it on.
- 🟥 **EXPERIMENTAL** on the chain steps: farming / turn-in / boss switching are mock-proven; which NPC
  opens each chain is not. Live check: accept a chain's first quest by hand, enable the runner, watch the
  board flip ⏳ → ⚔️ → 📤 → ✅.
- Bug found and fixed on the way: `Tools.White.Split` returns a set, so the first `ipairs` walk silently
  dropped every ➕ Extra goal pattern.
- 8 new controls (300 total, **21 tabs**). Suite `test34`: **38/38, `fails: 0`** (`Tests/v3.10.0-Quests.md`).

## What's new in v3.9.0 — 🤝 Trading (tab 7 of the finalization brief)

- **New tab: 🤝 Trading** (own `Supervise` slot `"Trading"`, 0.25 s tick): reads the trade window through
  `Tools.Scan.GetTradeState()` — sender plus **both offer panels** — then decides accept / decline / wait
  and fires the discovered trade remote.
- **Defaults are OFF**: a trade moves real items, so 🤝 Auto Accept (whitelisted) and ⛔ Auto Decline
  (strangers) both start off. ✅ Accept Now / ⛔ Decline Now are manual overrides.
- **⚖️ Value Guard** (`off` / `equal` / `profit`) weighs both panels by fruit rarity (mythical 4 · legendary
  3 · rare 2 · other 1) — `profit` refuses a losing deal even from a friend, `equal` refuses anything worse.
- **Safety**: the same sender is never acted on twice inside 10 s, and a generic `trade` remote is never
  used for accept/decline when its name says `send`/`offer`/`request`/`invite` — nor may an accept resolve
  to a `decline`/`cancel`/`reject`/`deny` remote (or the reverse). Wrong-remote fires are how hubs spam
  invites; this tab refuses instead.
- **📨 Send Trade Request** fires the discovered send remote with 🎯 Target player (payload None / Name /
  Invoke None) and labels itself unverifiable client-side.
- 🟥 **EXPERIMENTAL** on offer values: the panels are found by node name (`offer`/`give`/`have` vs
  `want`/`request`/`receive`), so a differently-named live UI falls back to whitelist-only. Live check:
  open a trade in Third Sea and watch the `Offered:`/`requested:` counts.
- 10 new controls (292 total, **20 tabs**). Suite `test33`: **36/36, `fails: 0`** (`Tests/v3.9.0-Trading.md`).

## What's new in v3.8.0 — 🎣 Fishing (tab 6 of the finalization brief)

- **New tab: 🎣 Fishing** (own `Supervise` slot `"Fishing"`, 0.1 s tick): rod → cast → bite → minigame
  input → reel → repeat, all discovered through `Tools.Scan` (`fishingPrompts`, `cast`/`reel` remotes and
  the fishing UI's `bite`/`minigame` nodes).
- **🪝 Cast Path** (Auto / Prompt / Remote) picks the path; **🕹️ Minigame Input** (click / E key) covers
  touch and keyboard alike.
- **⏱️ Cast Timeout** never fakes a catch: a cast with no bite is counted as `timeouts` and repeated.
- **Gates**: no rod → `detector offline — retry (no rod in the bag)`; no prompt and no remote →
  `detector offline — retry (no cast path)`; the paragraph always names rod, phase, prompt distance and
  the counters.
- 🟥 **EXPERIMENTAL** badge on the *bite signal*: a bite is read from the fishing UI's node name, so if the
  `timeouts` counter climbs while the bobber clearly dips, the node is named differently — reset with
  🔄 Rescan (the timeout keeps the loop honest meanwhile).
- Detector fix that came with it: `Tools.Scan.InstanceDistance` now walks up to the owning part, so a
  `ProximityPrompt`/`ClickDetector` has a distance (that is why the fishing prompt never resolved before).
- 9 new controls (282 total, **19 tabs**). Suite `test32`: **31/31, `fails: 0`** (`Tests/v3.8.0-Fishing.md`).

## What's new in v3.7.0 — 📈 Mastery (tab 5 of the finalization brief)

- **New tab: 📈 Mastery** (own `Supervise` slot `"Mastery"`, 0.25 s tick): reads the equipped weapon's
  mastery through `Tools.Scan`, then hover-farms with Kill Aura + skills until 🎯 Target mastery.
- **📈 Start / 🛑 Stop Mastery Farm** — Start arms the run; Stop ends it and turns the aura back off **only
  if this tab switched it on**, so your own Kill Aura setting is never hijacked.
- **Reaching the target stops the run** (`target reached (150/100) — stopped`) and flips its own toggle
  off — it never keeps farming past the goal.
- **No reading = no farming.** Blox Fruits does not always expose a mastery attribute; the paragraph then
  reads `Mastery: detector offline — retry (…)`, Kill Aura stays off, and nothing claims progress. That
  section carries a 🟥 **EXPERIMENTAL** badge with the live-verification step (equip a sword in Third Sea).
- Controls: 📈 Auto Mastery · 🎯 Target mastery (10–600) · ☁️ Mastery hover height (5–80) ·
  🌀 Use skills while farming · 🔤 Weapon name (blank = equipped) — all persisted in config v3 and reset by
  Reset All.
- 8 new controls (273 total, **18 tabs**). Suite `test31`: **33/33, `fails: 0`** (`Tests/v3.7.0-Mastery.md`).
- Housekeeping: dropped the `Library/Scan.luau` entry from `Website/api/lua.js` — the detector lives inside
  `Games/BloxFruits.luau` as `Tools.Scan`, so that path never existed.

## What's new in v3.6.0 — 🧠 Universal Hit Engine + 🛟 Survival

- `Tools.Hit` is now an ordered fallback chain (learned packet → tool → combat remote → skills → melee →
  click) instead of a single guessed remote, so a Lv.1 fist-only account keeps hitting; a detector miss
  shows the `⚠️ Fallback mode active` chip instead of switching features off.
- Auto-learn captures your own M1 hit remote (executor hook) and replays it; First Sea mode, touch profile,
  always-on `Tools.Survival`, and the floating-logo toggle fix. Evidence: `Tests/v3.6.0-HitEngine.md`.

## What's new in v3.5.0 — ⛵ Boat / Sail

- **New tab: ⛵ Boat** (own `Supervise` slot `"Boat"`, 0.1 s tick): spawn → helm → steer → arrival, all read
  through `GetBoatState()`.
- **⛵ Spawn Boat Now / 🕹️ Take The Helm** — fires the discovered spawn remote, then the boat's own prompt and
  seat. **🛑 Stop Sailing** zeroes the throttle.
- **🧭 Auto Sail** (default **OFF**): spawns when no boat exists, takes the helm, then steers toward the
  nearest **detected island**, stopping inside 📏 Arrive Distance.
- A boat has no heading remote — it is driven through its `VehicleSeat`; the tab writes
  `ThrottleFloat`/`SteerFloat` (pcall'd, 0.1 s) with a proportional steer. That whole section carries a
  🟥 **EXPERIMENTAL** badge because live seat handling is not mock-provable.
- Gates: no spawn remote → `detector offline — retry (no spawn remote)`; no seat → `no seat to steer`; the
  status paragraph always shows boat/seat/spawn-remote/heading.
- Detector gained a **17th kind, `remotes`** (catch-all) with its own deny list (`chat`/`gift`/`code`/`group`/
  `team`/`admin`/`command`/`report`/`kick`/`ban`) so a remote named `SpawnBoatRequest` resolves while a
  `ChatCommandRelay` never does.
- 7 new controls (253 total, 17 tabs). Suite `test29`: **16/16** (`Tests/v3.5.0-Boat.md`).

## What's new in v3.4.0 — 📦 Storage

- **New tab: 📦 Storage** — deposits fruit from the backpack into the dock/storage the game exposes, read
  through `GetStorageState()` + `GetInventory()`. Own `Supervise` slot (`"Storage"`).
- **📤 Auto Store Fruit** (default **OFF**) keeps depositing until the bag is down to **🎒 Keep Fruit In Bag**,
  storing the **lowest rarity first** so a mythical is never dumped by accident.
- **Verified**: each deposit fires the discovered store remote once, then re-reads the bag — the count only
  drops if the deposit really happened, otherwise `bag unchanged (payload may differ on this build)`.
- **⏱️ Store Cooldown** 1–15 s (default 2) between deposits; **🧾 Store Payload** dropdown because a
  remote's arguments cannot be discovered.
- Gating: out of range → `not near storage`, no remote fire; missing remote → `detector offline — retry
  (no store remote)`; the status paragraph always says which.
- 6 new controls (246 total, 16 tabs). Suite `test28`: **17/17** (`Tests/v3.4.0-Storage.md`).

## What's new in v3.3.1 — every state getter the tabs need

`Tools.Scan` now exposes the full read surface, each getter individually cached and `nil`-on-failure:

| Getter | TTL | Returns |
|---|---|---|
| `GetInventory()` | 5 s | Backpack + equipped tools with `name`/`equipped` |
| `GetMastery(tool)` | 5 s | mastery number from tool attributes, `nil` if unknown |
| `GetQuestState()` | 2 s | `hasQuest, questName, mobName, current, required, npcName` parsed from the tracker |
| `GetRaidState()` | 2 s | `inRaid, raidType, wavesCleared, bossSpawned, canEnter, chipCount` |
| `GetBoatState()` | 1 s | `hasBoat, hp, maxHp, position, seatOccupied, distance` |
| `GetFishingState()` | 0.5 s | `hasRod, rod, castState, biteActive, minigameActive` |
| `GetTradeState()` | 1 s | `incomingRequest, sender, offered, requested, myOffer` |
| `GetStorageState()` | 2 s | `nearStorage, storageType, distance, storageRemote` |
| `GetEventState()` | 2 s | `kitsuneIsland, fullMoon, meteor, chalice, mirage, sharkAnchor` |

- `GetRemote(pattern, timeout?)` now **refreshes on a miss** and can wait a bounded moment (≤2 s) for a
  name to appear; `GetModel(pattern, parent?)` can be scoped to one container.
- `WatchEvent` returns a **disconnect handle** and keeps **per-subscriber** memory, so a late subscriber
  still receives what is already discovered without duplicates, and re-arms after an instance is replaced.
- `GetStock()` entries now carry `rarity` and `price`.
- Suite `test27`: discover → cache → refresh → `nil` → watch → reconnect, plus all nine getters
  (`Tests/v3.3.1-ScanState.md`).

## What's new in v3.3.0 — 🌋 World Events

- **New tab: 🌋 Events** — Kitsune / Full Moon / Meteor / Chalice / Mirage, detected from
  `Tools.Scan.Get("events")` plus `GetLightingState()` for the moon window. Pure detection: the tab
  fires **no remote**.
- **Live list**: `● Key · name · distance`, nearest first, refreshed at 1 Hz, with a separate lighting
  line (`clock · day/night · brightness · full moon (object)`).
- **🔔 Alert On Event Spawn** — `WatchEvent` toasts + logs the moment a matching spawn appears, once per
  instance (no duplicate toasts on the next refresh), respecting 🕯️ Event Filter and 📏 Alert Range.
- **🏃 Walk To Events** (default OFF) with ⏱️ Travel Cooldown 5–60 s; `🏃 Go To Nearest Event` for one
  walk. Lighting-only events are listed but never "walked to".
- Detector offline ⇒ `detector offline — retry` in the list, no walk, `GoNearest` refuses **without
  moving you**.
- Own `Supervise` slot (`"Events"`), 1 s tick. 7 new controls (240 total, 15 tabs).
- Suite `test26`: **19/19 detect → attempt → verify**, 0 remote fires (`Tests/v3.3.0-WorldEvents.md`).

## What's new in v3.2.2 — 🍒 Sniper buys from the dealer

- **🛒 Auto Buy From Dealer** (default **OFF**, it spends) fires the **discovered** shop remote for the
  best stock entry at or above your tier. Auto-buy is independent of Auto Snipe — you can buy without
  chasing ground fruit.
- **🧾 Purchase Payload** dropdown — `Name`, `Name + 1`, `Invoke Name`. A remote's name is discoverable,
  its arguments are not, so the shape is yours to pick instead of a hidden guess.
- **⏱️ Buy Cooldown (s)** 2–30 (default 5): every attempt is `pcall`'d and rate-limited, one fire per attempt.
- **Verified, not assumed**: after each fire the stock is re-read; the buy only counts if the entry
  actually disappeared. Otherwise the status says `stock unchanged (payload may differ on this build)`.
- **🛒 Buy Best Stock Now** button for a single attempt; `Buy status` paragraph shows armed/off, payload,
  count and last result at 1 Hz.
- Detector offline ⇒ `detector offline — retry (shopRemotes)` and **zero** remote fires.
- The section keeps its 🟥 **EXPERIMENTAL** badge: the flow is mock-proven (`test25`: 23/23), the live
  payload shape is not.

## What's new in v3.2.1 — `Tools.Scan` facade

- The five lookups every tab is built on, all `pcall`'d, all `nil` on failure, never throwing:
  **`GetRemote(pattern)`**, **`GetModel(pattern)`**, **`WatchEvent(pattern, cb)`**, **`GetStock()`**,
  **`GetLightingState()`**.
- **1 s lookup cache** (`Tools.Scan.LookTTL`) so a hot loop can't hammer the walker; the cache is
  invalidated by every 60 s (configurable) walk.
- `WatchEvent` replays matches already discovered, then fires once per newly discovered instance and
  once more if an instance is destroyed and replaced — never twice for the same object.
- `GetStock` prefers the open dealer GUI (containers that name themselves shop/store/dealer/stock) and
  falls back to world dealer names; tier ranking stays in 🍒 Sniper.
- `GetLightingState` reads clock/brightness/fog plus any moon-named object in `Lighting`, for the
  Full Moon / event windows.
- 🍒 Sniper's stock reader now goes through `GetStock()` (one reader, one cache).
- Suite `test24`: **28 checks + 1 injection check, `fails: 0`** (`Tests/v3.1.0-ScanAPI.md`).

## What's new in v3.2.0 — 🍒 Sniper

- **New tab: 🍒 Sniper** — its own tab, its own `Supervise` loop (`"Sniper"`), killable on its own.
- **Live spawns**, read from `Tools.Scan` (`fruitModels`): the six best spawns in range, each with tier and distance, re-rendered every second. No polling of `workspace` from the UI.
- **Auto Snipe**: walks to the highest-tier spawn inside 📏 Snipe Range and fires its prompt, on a ⏱️ cooldown. Rarity filter (Any / Rare / Legendary / Mythical) uses a tier table, so a model rename cannot break it.
- **Dealer stock**, parsed from whatever shop GUI is open (`PlayerGui` text that names a real fruit) plus dealer models the detector found — with 🔄 Refresh Stock and a stock list you can read.
- **🏪 Walk To Dealer** opens the dealer when the stock holds something at your tier. The purchase click is **not** automated and never will be guessed: a shop remote's arguments cannot be discovered from the client — that leg carries a 🟥 **EXPERIMENTAL** badge.
- Detector offline ⇒ the tab says **"detector offline — retry"**, the loop does a stated no-op, and nothing teleports. 8 new controls (229 total, 14 tabs).
- Suite `test23`: **27/27** read → call → write checks, 0 errors (`Tests/v3.2.0-Sniper.md`).

## What's new in v3.1.0 — Tools.Scan (self-healing detector)

- **`Tools.Scan`** is the one place the hub learns game names. It walks `workspace` + `ReplicatedStorage` + `Lighting` on a bounded budget (25,000 nodes, depth 9) and classifies what it finds into 16 kinds: combat / store / trade / shop / raid remotes, fishing prompts, fruits, chests, islands, enemies, NPCs, boats, shops, storage objects, world events and raw prompts.
- **Nothing downstream hardcodes a name.** `Tools.Hit.Scan` now reads its combat remotes from the detector, so a renamed remote is picked up on the next walk instead of silently breaking the silent-hit path.
- **Self-heals** on a timer (default 60 s, slider 15–300 s), on a game-version change, and immediately after a respawn (folders are rebuilt on death). `OnChange(kind, fn)` lets a feature react without polling.
- **Fails loudly, not silently:** a kind with no matches is marked offline, the Settings paragraph lists exactly which kinds are offline, and features gate on `Online(kind)` — no toggle is allowed to pretend.
- New controls: Settings → 🔎 Feature detection (live detector paragraph, ⏱️ Scan Interval, 🔄 Rescan Now). 221 controls total.
- Its own suite (`test22`) proves read (discovery + rename self-heal + deny-list), call (Refresh/OnChange/Hit.Scan consumption) and write (cache, status, subscriber payload), plus budget, offline and respawn behaviour.

## What's new in v3.0.0 — Walver H7B

- **New UI framework, written from scratch: `Library/H7B.luau`.** Glass panels, a left tab rail with a sliding indicator, animated pill toggles, drag sliders with live bubbles, searchable dropdowns, keybind chips, pooled toasts, a command palette overlay, modals, a log panel, a colour picker, a profile chip and a live status strip (version · uptime · ping · modules · controls). The legacy window is still there and is used automatically if H7B ever fails to download.
- **8 themes** (Walver Dark, Light, Void, Ocean, Blood, Meow, NoLag, Legacy) + `SetCustomColors` for a fully custom palette, **UI Scale 60–160 %** that scales the whole 8 px grid, and one animator that every control goes through (turn animations off and nothing breaks).
- **Mobile layout**: bottom tab bar, ≥ 44 px touch targets, drag-anywhere window, minimiser that survives the switch.
- **Config schema 3** — `WalverHub/config_v3.json` with a `ui` block (engine, theme, scale, animations), auto-save/auto-load, profiles, clipboard export/import, **v2 and v1 files migrated on first load**, plus **♻️ Reset All Settings** which restores the snapshot taken before any config load.
- **Same 13 tabs, same defaults, 219 controls** (was 216): the three additions are UI Framework, H7B Theme and Reset All. Every existing control renders on H7B unchanged, and the hub's own command palette still indexes all of them.
- Still **199 of Roblox's 200 top-level locals**, one scheduler, one ESP renderer, one tween engine, one safety monitor, and still mock-tested only.

## What's new in v2.5.0 — hub-grade parity pass

Everything below is **new controls on top of the v2.4.2 window** (13 tabs, 216 controls now vs 161 before). Baseline toggles, labels, defaults, tab order and the 🎄 Christmas tab position are unchanged.

- **🛰️ Hover engine (RedzHub-style float).** Kill Aura can lift you to a set height above the ground and hold you there with a velocity lock (or CFrame lock / platform part), with smooth XZ following, anti-fall strength, and a ceiling clamp. Controls: Auto Hover, Hover Height, Hover Style, Anti-Fall Strength, Ceiling Handling, Smooth XZ.
- **💥 Kill Aura v2 (sphere, not a dome filter).** The scan no longer filters by height, so mobs **below** you are still hit; there is a per-enemy cooldown, a global hits-per-second cap (never a packet cannon), optional teleport-to-target, and optional player targeting that still respects the whitelist. **⚡ Hit Through Combat Remotes is opt-in and OFF by default** — remote names change between game updates, so the default stays on the equipped weapon.
- **🧲 Bring Mobs (Void style).** Mobs are pulled **in front of** you at a configurable offset with random X/Z spread, a max-mobs-per-pass cap, a throttle, a Y offset, and a boss skip.
- **🎯 Aim & Dodge.** Camera lead-aim with a configurable miss chance, and a dodge that fires on damage spikes — both defaults off, both bounded so they cannot fling you across the map.
- **🗺️ Waypoints.** Save / teleport / delete named spots. Travel uses the v2.4.2 safe-landing path (`exact` mode: the saved spot is one you already stood on, so it never trades it for "some other island's floor"), and the dropdown refreshes after every save or delete.
- **🗂️ Config v2 (schema 2).** `WalverHub/config_v2.json`, auto-save every 5 s on change, auto-load on join, named profiles, JSON **export/import through the clipboard**, and a v1 reader that migrates old keys (`RenderDistance → ESP_MaxDistance`, `CollectDistance → CollectRange`, `AuraRange → KillAuraRange`, `HoverHeightFarm → FarmHeight`, …). When an imported value cannot be applied live, the hub says "re-execute to apply" instead of pretending.
- **⌨️ Rebindable keybinds.** Pause (P), Kill Aura (K), Fly (F), ESP (E), Hover (H), Palette (RightCtrl) — each one a text box, stored in config v2. Key matching is exact-name only, so one press fires one action.
- **🔎 Command palette.** Type part of any control name and run it. It wraps `Window:MakeTab` + every `Add*` call, so its index is the real window (216 entries), not a hand-written list.
- **📜 Log & toasts.** A ring buffer (retention slider, verbosity dropdown, Copy Log) that every subsystem writes to, plus a single toast router so notifications are rate-limited instead of spamming.
- **🤝 Whitelist.** Names, user IDs and friends are excluded from the aura, the player hunter and bring-mobs.
- **Kept honest:** still **199 of Roblox's 200 top-level locals**, one scheduler, one ESP renderer, one tween engine, pcall'd + rate-limited remote calls, and **default-off** for every detection-sensitive or spend feature.

## What's new in v2.4.2

- **🛡️ Teleports can't drown you any more.** The old teleport dropped you 5 studs above the location **marker** — in Blox Fruits that marker is inside the island mesh or out on the water, so you arrived inside geometry, fell into the sea and died (and the smooth version flew across open water the whole way). Now:
  - a **downward raycast** from 400 studs up finds the real **top surface** and lands you on it (never inside or under the island),
  - if there is no floor under the marker (floating islands), the hub finds the nearest island part and lands on **its** top,
  - trips longer than **250 studs** hop to **240 studs above the destination** and descend vertically, so you never skim the ocean,
  - a post-check lifts you back on top if you end up under the landing spot,
  - **🌊 Water Guard** watches you every second and pulls you back to the last solid ground if you ever swim or fall under the map.
  - All of it also applies to quest-NPC travel, fruit/chest pickups, the Christmas route and Leviathan (heart delivery, Frozen Dimension, Spy) — not just the Teleport tab. New controls: 🛡️ Safe Landing, 🌊 Water Guard, 🛫 Sky-Hop Height, 📏 Sky-Hop Distance.
- **🎯 Grind anything by name.** The 🧟 Mob Name box now accepts **partial names** and searches `workspace.Enemies`, then the whole map for live Humanoid models — so event mobs and bosses that spawn outside the usual folder are farmable too.
- **🎄 Christmas stays right under ⚔️ Main** and gains **🎁 Auto Collect All Gifts (one switch)**: one toggle turns on the Christmas route + free-fruit presents + gift boxes + drop pickups, and syncs the individual switches. Candy-spending options stay off.
- **Mock-tested, not live-tested.** New suites cover: teleport onto a floating island whose marker is *below* the island (lands on the top surface), water-guard rescue from Y=-60, the actual Teleport-tab button click, the Christmas one-switch, and partial-name farming of a mob that lives in `Map`.

## What's new in v2.4.1

- **👁️ ESP rewritten and fixed.** Island ESP was a dead toggle: it only matched a **model** in `workspace` whose name was *identical* to a location name, and Blox Fruits keeps most islands under `Map` / as CFrame markers. It now looks in `workspace`, any Map/Island folder, and finally falls back to the game's own `_WorldOrigin.Locations` markers — so the toggle always draws something. Every category is nearest-first, distance-capped and hard-limited (90 objects), labels show distance (plus HP / bounty), and turning all ESP off now clears every leftover highlight.
- **🍒 One driver instead of two.** Before, the collector and the farm loop fought over your character. Now, while a farm mode runs, the farmer treats a nearby fruit/chest as its top-priority target, and the standalone collector only works when nothing else is farming. New **📏 Auto Collect Range** (default 800) keeps pickups from dragging you across the map.
- **⏸ Pause / Resume all automation** (Info → 🛡️ Protection). Freezes farm, event, collector and guard actions without re-executing the hub, and shows the paused state in the protection card.
- **👥 Auto hop empty servers** (Misc): if the server stays at or below your player count for 45 s, the hub hops to a busier one.
- **⭐ Rare fruit alert** (ESP tab): pings you when a Dragon / Kitsune / Leopard / Dough / Spirit class fruit spawns in the server.
- **🎲 Smarter skills.** Skill keys now fire in random order, at most three per burst, with a small gap between them (a fixed same-frame Z/X/C/V/F burst every 5 s is the easiest pattern to flag and wastes cooldowns). **💀 Auto Respawn** now clicks the game's respawn button instead of waiting for the timer.
- **Bug fixes found while doing this:** the fruit scan cache could look permanently empty for the first seconds of a session (a `tick()` near 0 compared against 0), and `FirePrompts`/`GoToModel` were defined *after* the farm loop that uses them, so collecting during a farm threw "attempt to call a nil value".
- **Mock-tested, not live-tested.** ESP scanning, distance caps, clearing, all-on/off, pause, farm+collect priority, rare alerts, empty-server hops and every settings toggle were exercised in a mock Roblox harness. Game object names still need a live check.

## What's new in v2.4.0

- **🎄 New Christmas tab** (right below ⚔️ Main). Full Update-31 route: fly to the North Pole, hold the present circle for the free fruit drops, break gift boxes, farm Elves for Candy, pick up Ornaments / Stockings, fight Krampus, optionally do the chimney deliveries, and optionally buy from the candy shops / roll the Winter Gacha. Every step is its own toggle, and candy-spending steps are **off by default**.
- **🧭 North Pole that finds itself.** The island is located through the game's own `_WorldOrigin.Locations` list (First Sea: beside Frozen Village, Second Sea: near Cursed Ship, Third Sea: the Candy Cane island in Sea of Treats), so nothing is hardcoded. If your server names it differently, stand on the island and press **📌 Mark North Pole Here** once.
- **🐋 Leviathan hunt** (💀 Boss → 🐋 Leviathan Hunt). Dedicated chain: heart > tails/segments > head > Frozen Watcher > Frozen Dimension > Spy bribe (with a fragment cap). The Heart is harpooned with your Beast Hunter harpoon and flown to Tiki Outpost before it expires.
- **🧠 Smart Guard** (🛡️ Safety → 🧠 Smart Guard): anti-stuck re-planning (only when a farm mode is on and nothing has moved for 4 minutes, kills count as progress), clean resume after death, and a lag guard that slows attacks/remote calls when ping stays high — because dropped inputs are what actually breaks a farm.
- **🎲 Smarter humanizing.** Remote calls now jitter their pacing too (not just attacks), and every event loop uses the same randomized timing, stuck-target skipping and yielding supervision as the farm loops.
- **Mock-tested, not live-tested.** The Christmas and Leviathan engines, the Smart Guard and all new UI callbacks were exercised in a mock Roblox harness (load, route, fights, prompts, GUI clicks, death/resume, anti-stuck, conflicts, on/off mid-fight). Confirm the event-specific object names in game before you rely on them.

## What's new in v2.3.0

- **🛡️ Item insurance.** Add items (or fruits) to the insurance list in Safety → 🛡️ Item Insurance. Use "Insure Equipped Item" to add the tool you are holding. If an insured item is missing from your backpack and character for about 9 seconds, the hub recovers it with the method you choose: Farm Nearest Mobs, Collect Fruit, or Auto Boss. You get a notification when it goes missing and when it is back.
- **Not live-tested.** Insurance is checked with a mock harness only. Confirm it in game before you rely on it.

## What's new in v2.2.4

- **🎬 Window animation.** The window pops out of the floating logo button with a paint splash and folds back into it when closed. Styles: Paint Pop (default), Slide, Zoom, or Off. Speed is 50–200%. Settings → 🎬 Animations.
- **🔘 Button press effects.** Buttons squash when pressed and spring back. Turn off in Settings → 🎬 Animations.
- **✨ Floating button.** Glowing outline, hover grow, press squash, and a spin on tap. Turn off in Settings → 🎬 Animations.
- **Harness only.** The animations are checked with a mock harness, not in Roblox yet. Confirm them live.

## What's new in v2.2.3

- **🐙 Sea beast options.** Sea Beast Filter (name parts such as `Leviathan`), Sea Beast Hover Height, and Sea Beast Max Fight time are all configurable in the Boss tab.
- **⛵ Auto Sea Event.** Farms sea event enemies (ships, sharks, sea crews). The Sea Event Names box is a best guess, so check the names in game.
- **📋 Parity list.** `Docs/REDZ-PARITY.md` lists what is built, what is partial, and what is still missing compared with Redz Hub.
- **🗂️ Every control, listed.** `Docs/FEATURES.md` is the full inventory of the window (13 tabs, 161 controls) with each description, range and default.

## What's new in v2.2.2

- **🌀 Full tween system.** Every move (NPCs, enemies, islands, fruit, chests, teleports) now runs through one engine.
- **🧱 Tween through walls.** Your collisions are off during a trip and restored when it ends (toggle in Settings).
- **⚡ Speed.** Tween Speed goes up to 1500 studs/s. Safe Mode caps it at the Safe Mode Tween Cap (default 350, range 100–1000). Turn Safe Mode off to remove the cap.
- **🌀 Tween Mode.** Smooth (default) flies at the set speed. Instant jumps in one step, and is never used while Safe Mode is on.
- **⬆️ Arc height.** Lifts the trip over obstacles. 0 is a straight line.
- **⏹ Stop Movement.** Stops the current tween now, from Settings or the Teleport tab.
- **🕊️ Hover while moving.** The character stays in the air for the whole trip, and the low-HP escape cancels any trip in progress.

## What's new in v2.2.1

- **🕊️ Hover that does not fall.** A per-frame anchor holds the character at the farm height while it moves, tweens and attacks. Gravity no longer drops it between attack steps.
- **🛟 Low-HP escape.** Below the configurable HP percent (default 50), the hub stops all attacks and lifts you to the sky until you heal to the resume percent (default 90). Escape percent, resume percent and height are all sliders in the Safety tab.
- **⚔️ Auto Farm quest start fixed.** `StartQuest` now receives the quest line and its number (for example `BanditQuest1`, `1`), which is the format the game expects.
- **🚢 Sea travel reports results.** The hub checks whether the server moved you, retries once, and tells you why it was refused.
- **🎨 Theme switching repaints the whole window.** Choosing a palette now recolors the elements that were already on screen.
- **🧲 Kill aura no longer lifts you.** Enemies are pulled sideways, so the hover feedback loop that climbed the character is gone.

## What's new in v2.2

- **🔧 Frozen toggles fixed.** The cause was farm loops that could run without yielding, which freezes the client with no error. Every loop now yields on every pass, each loop runs under a supervisor that restarts it after a backoff if it throws, and every server call is time-boxed (6 s), so one stuck remote can't hang the hub.
- **🎯 Stuck-target protection.** A mob that takes too long (90 s, 240 s for bosses) is skipped for 60 s and the hub moves to the next target. Quest farming now finds the right mob (the quest's display name, e.g. "Bandits", isn't always the mob's model name, "Bandit").
- **🛡️ Safe Mode (on by default).** Caps WalkSpeed at 40, Fly at 80 and JumpPower at 120, tweens instead of teleporting, slows attacks and remote calls to human pace.
- **☕ Random Breaks (on by default).** Rests 45–150 s every 25–45 minutes of farming, like a real player. Combat pauses during the break.
- **🎨 Themes.** New default **Nebula Violet**, plus **Abyss Ocean** and **Ember Gold**. Darker is still available. Pick one under ⚙️ Settings → 🎨 Theme.
- **📊 Richer Info tab.** Session stats (kills, quests, levels and bounty gained, time to next break) and a Protection card that shows your active safety settings at a glance.
- **Config restore.** Saved toggles and sliders reload correctly on re-execute.

Honest note: no script can make an account "unbannable". Safe Mode, breaks and humanized timing reduce the signals that get accounts flagged. They do not remove the risk. Use at your own risk.

## Features (v2.1)

- **🌊 Sea-aware (new)** — detects First / Second / Third Sea (place ID → `LEVEL_CAP` → level fallback) and shows only what works there: sea-specific boss list, cake mobs in Sea 3 only, travel buttons, sea shown in the window title, Info tab and notifications.
- **⭐ Info** (top tab)
  - Banner + logo, live **status of what the hub is doing right now** (Void-hub style)
  - **Player Profile** — name, level, bounty/honor, fragments, race
  - **Server Info** — FPS, ping, players, **current sea**, session time, executor, Job ID
  - Discord invite card, copy loadstring / Job ID / invite
- **⚔️ Main**
  - Auto Farm Level (quest-aware: accepts the right quest, farms, re-accepts per task count)
  - Auto Farm Nearest, Auto Click, Bring Mobs (+ distance), Farm Height
  - Weapon selector (auto-equip) + Refresh Weapons
  - Auto Stats (Melee / Defense / Sword / Gun / Demon Fruit) + Add Points Now
  - Teleport To Target Enemy
- **💥 Combat**
  - Kill Aura (+ configurable range)
  - Auto Farm Players (Bounty Hunter) + hover height + **friends guard**
  - Use Skills (Z X C V F picker), Auto Buso Haki
- **🎄 Christmas (new tab)**
  - Auto Christmas Event route: presents, gift boxes, Elves/Candy, Krampus, pickups, chimneys
  - North Pole auto-detect + manual mark, live candy/route status, one-pass "Collect Everything"
  - Optional candy shops (2x EXP / fragments / Elf & Santa Hat / Sleigh) and Winter Gacha — spend only when ticked
- **💀 Boss**
  - **🐋 Leviathan Hunt** — Spy bribe (fragment cap), Frozen Dimension, Frozen Watcher, tails/segments before the head, Heart harpoon + Tiki Outpost delivery, readiness check
  - Auto Boss Farm with **per-sea boss lists** (16 Sea 1 / 9 Sea 2 / 11 Sea 3 bosses, mined from the game) + auto-detect via the game's own `IsBoss`/`RaidBoss` attributes + Refresh Bosses
  - **🍰 Farm Cake Mobs** (Cake Prince spawn progress, Sea 3)
  - Auto Elite Hunter, Auto Sea Beast, Auto Kill Mob (any enemy by name)
- **🏃 Player**
  - WalkSpeed, JumpPower, Fly (WASD + Space/Ctrl), Noclip, Infinite Jump
  - No Stun, Anti-AFK, Reset Character
- **👁️ ESP**
  - Player ESP (bounty), Enemy ESP (HP), Fruit ESP, Chest ESP, Island ESP, Sea Beast ESP, NPC ESP
  - Fullbright, Clear All ESP
- **🍒 Fruit**
  - Auto Collect Fruit, Auto Collect Chest, Collect Nearest Fruit Now
- **🗺️ Teleport**
  - All `_WorldOrigin` locations (instant or fly-to), Teleport To Quest NPC, **Teleport To Any NPC (+ refresh)**
  - **🌊 Travel Between Seas** (TravelMain / TravelDressrosa / TravelZou remotes)
  - Join Pirates / Marines
- **🛒 Shop**
  - Buy swords / guns / items, all fighting styles, Buso & Ken Haki, Race Reroll, **Reset Stats**
  - Redeem All Codes
- **🔧 Misc**
  - 🚀 FPS Boost (particles/trails/beams/shadows/water off — no-lag), 🖼️ Low Graphics
  - Server Hop, Rejoin, Copy Job ID
- **🛡️ Safety (new tab)**
  - **🧠 Smart Guard** — anti-stuck re-planning, resume after death, lag guard with a ping limit
  - **🚨 Staff Watch** — auto **leave** or auto **rejoin** when a listed staff name / user ID joins
  - **🎲 Humanized Attacks** — ±30% random delay jitter + hover wobble (anti robotic pattern, on by default)
  - **🤝 Don't Attack Friends**
  - **🔄 Auto Rejoin Every X Hours** (session refresh)
  - **🐌 Auto Hop On Low FPS** (FPS under limit for a minute → hop)
- **⚙️ Settings**
  - Tween speed, attack delay, UI scale, Destroy UI
  - **Everything configurable — settings auto-save and reload on next execute**

## Using the hub

- Tap the **floating logo button** on screen to open/close the UI (it's draggable), or press **RightControl**.
- The **⭐ Info tab** shows exactly what the script is doing at any moment.
- Config persists between sessions via the executor's file storage (`WalverHub/LibrarySettings.json`).

## Website

- Landing page like nolag.wtf: **https://walver-hub.vercel.app**
- `/api/lua?file=main.luau` (and the other Lua files) are proxied **live from GitHub main**, so any update merged to the repo is live on the next execute — no new loadstring ever.
- Deployed on Vercel (project `walver-hub`, root files: `vercel.json`, `Website/`).

## Updating

1. Push changes to `main` (Game script: `Games/BloxFruits.luau`; loader: `main.luau`).
2. Users get the update automatically next time they execute. Nothing to re-share.

> ⚠️ Using exploits can get your account banned. Use an alt account and at your own risk.
