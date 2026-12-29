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

### Optional settings

```lua
local Settings = {
  JoinTeam = "Pirates"; -- Pirates / Marines (auto-join on load)
}

loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))(Settings)
```

## Features (v2.0)

- **⭐ Info** (top tab)
  - Banner + logo, live **status of what the hub is doing right now** (Void-hub style)
  - **Player Profile** — name, level, bounty/honor, fragments, race
  - **Server Info** — FPS, ping, players, session time, executor, Job ID
  - Discord invite card, copy loadstring / Job ID / invite
- **⚔️ Main**
  - Auto Farm Level (quest-aware: accepts the right quest, farms, re-accepts per task count)
  - Auto Farm Nearest, Auto Click, Bring Mobs (+ distance), Farm Height
  - Weapon selector (auto-equip) + Refresh Weapons
  - Auto Stats (Melee / Defense / Sword / Gun / Demon Fruit) + Add Points Now
  - Teleport To Target Enemy
- **💥 Combat**
  - Kill Aura (+ configurable range)
  - Auto Farm Players (Bounty Hunter) + hover height
  - Use Skills (Z X C V F picker), Auto Buso Haki
- **💀 Boss**
  - Auto Boss Farm (dropdown or auto-detect) + Refresh Bosses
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
  - All `_WorldOrigin` locations (instant or fly-to), Teleport To Quest NPC, Join Pirates / Marines
- **🛒 Shop**
  - Buy swords / guns / items, all fighting styles, Buso & Ken Haki, Race Reroll
  - Redeem All Codes
- **🔧 Misc**
  - 🚀 FPS Boost (particles/trails/beams/shadows/water off — no-lag), 🖼️ Low Graphics
  - Server Hop, Rejoin, Copy Job ID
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
