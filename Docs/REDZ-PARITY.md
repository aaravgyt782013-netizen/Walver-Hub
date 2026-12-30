# Walver Hub vs Redz Hub: feature parity (v2.2.3)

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
| Sea | Auto Sea Beast (Leviathan) | 🟡 | Boss → Elite / Sea Beast |
| Sea | Sea Beast Filter (e.g. `Leviathan`) | ✅ | Boss → Sea Beast Filter |
| Sea | Sea Beast Hover Height | ✅ | Boss → Sea Beast Hover Height |
| Sea | Sea Beast Max Fight time | ✅ | Boss → Sea Beast Max Fight |
| Sea | Auto Sea Event (ships, sharks, sea crews) | 🟡 names are a guess | Boss → Auto Sea Event + Sea Event Names |
| Sea | Sea-to-sea travel | 🟡 server-side, depends on story and level | Teleport → Travel Between Seas |
| Movement | Tween system (through walls, speed, arc, modes, stop) | ✅ | Settings → Tween System |
| Movement | Hover that does not drop, low-HP escape | ✅ | Safety → Low-HP Escape |
| Stats | Auto Stats, Auto Haki, Buso, skills | ✅ | Main, Combat |
| Fruit | Fruit collect, fruit ESP | ✅ | Fruit, ESP |
| Fruit | Fruit store, fruit sniper alerts | ❌ | — |
| Raids | Auto Raid, Auto Dungeon | ❌ | — |
| Mastery | Fruit and sword mastery farm | ❌ (Auto Farm Nearest is the closest option) | — |
| Race | Race V4 (Temple of Time, Mirage, Dojo, Belt) | ❌ | — |
| Ship | Auto Ship (ship raids) | ❌ | — |
| Insurance | Item insurance: list items to protect. If one goes missing for ~9s, the hub grinds to get it back | ✅ (v2.3.0, not live-tested) | Safety → 🛡️ Item Insurance |
| Teleport | Islands, NPCs, safe spots | ✅ | Teleport |
| Safety | Anti-AFK, staff auto-leave, auto-rejoin, safe mode, random breaks | ✅ | Safety, Misc |
| UI | Themes, Info tab, Diagnostics report | ✅ | Settings, Info |

## How to read the ❌ rows
Each one needs game-specific names (remotes, NPC names, raid chips, race items). Those are not checked in this codebase, so the hub doesn't guess them. Adding a feature without checking the names would make a toggle that does nothing, which is what caused the earlier stuck-toggle problems.

## Hub limits to know about
- Roblox allows 200 top-level locals per script chunk. The main hub file is at 199 of 200, so new features must go into tables (see `SeaNameTools`), not new top-level locals.
