# Walver Hub

- **Walver Hub** is a free, keyless Blox Fruits automation script (works in **Delta Executor** and other executors).
- Blox Fruits only (Meme Sea support removed).

## Loadstring (Delta / any executor)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/aaravgyt782013-netizen/Walver-Hub/refs/heads/main/main.luau"))()
```

### Optional settings

```lua
local Settings = {
  JoinTeam = "Pirates"; -- Pirates / Marines (auto-join on load)
}

loadstring(game:HttpGet("https://raw.githubusercontent.com/aaravgyt782013-netizen/Walver-Hub/refs/heads/main/main.luau"))(Settings)
```

## Features (v1.1)

- **Main**
  - Auto Farm Level (quest-based: accepts the right quest for your level, flies to the NPC, farms the targets, re-accepts when the task count is done)
  - Auto Farm Nearest
  - Auto Click, Bring Mobs (+ distance), Farm Height / hover, Use Skills (Z X C V F picker)
  - Weapon selector (auto-equip) + Refresh Weapons
  - Auto Stats (Melee / Defense / Sword / Gun / Demon Fruit) + Add Points Now
  - Teleport To Target Enemy, live Status paragraph (level + current quest)
- **Boss**
  - Auto Boss Farm (pick a boss or "None" for any known boss) + Refresh Bosses
  - Auto Elite Hunter, Auto Sea Beast
  - Auto Kill Mob (any enemy by exact name, teleports to its spawn point)
- **Player**
  - WalkSpeed, JumpPower, Fly (WASD + Space/Ctrl), Noclip, Infinite Jump
  - No Stun, Anti-AFK, Reset Character
- **ESP**
  - Player ESP (bounty), Enemy ESP (HP), Fruit ESP, Chest ESP, Island ESP, Sea Beast ESP, Clear All ESP
  - Fullbright
- **Fruit**
  - Auto Collect Fruit, Auto Collect Chest, Collect Nearest Fruit Now
- **Teleport**
  - All `_WorldOrigin` locations (instant or fly-to), Teleport To Quest NPC, Join Pirates / Marines
- **Shop**
  - Buy swords / guns / items (Cutlass, Bisento, Kabucha, Soul Cane, Bazooka, Dark Dagger, Tomoe Ring, ...)
  - Buy fighting styles (Superhuman, Death Step, Sharkman Karate, Electric Claw, Dragon Talon, Godhuman, Sanguine Art, ...)
  - Redeem All Codes
- **Settings**
  - Tween speed, attack delay, UI scale, Server Hop, Rejoin, Destroy UI

Press **RightControl** to hide/show the UI.

> ⚠️ Using exploits can get your account banned. Use an alt account and at your own risk.
