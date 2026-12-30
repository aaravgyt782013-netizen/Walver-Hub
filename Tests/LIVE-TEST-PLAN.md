# Live test plan — v3.11.0 / v3.1.0-final

One page, in order. Everything here is the **live** half that the mock harness cannot prove (see
`Docs/v3.1.0-RELEASE.md` §7a for the same list with the reasoning). The build is mock-tested only; this is
where you find out what the real server does.

Load:

```lua
loadstring(game:HttpGet("https://walver-hub.vercel.app/api/lua?file=main.luau"))()
```

## 0. Boot (30 s)

| Check | Expected |
|---|---|
| Icon appears, tap it | hub opens/closes (tap the logo again → closes). This was broken in v3.5.0 and is fixed in v3.6.0 |
| Status bar | shows a status line; possible chips: `⚠️ Fallback mode active`, `🏝️ First Sea mode`, `🛟 Survival` |
| Toasts | on First Sea / low level: `Tap M1 once to learn this game's hit packet.` |
| Tabs | 22 tabs; ⭐ Info → Status paragraph updates every second |

## 1. Kill Aura at Lv.1, fists only (First Sea) — the v3.6.0 fix

1. Stand near Bandits (or any mob) with **no sword and no fruit**.
2. Wait for the learn toast → tap **M1 once**.
3. Turn on **💥 Kill Aura**.
4. Expect: `💥 Kill Aura: n hits (…) · <step>` where step is `learned`, `melee`, `tool` or `click`.
   If it says `fallback`-anything, the chain is working as designed — a detector miss no longer disables it.

## 2. Safe Zone start

1. Stand **inside the Safe Zone**, turn Kill Aura on.
2. Expect: aura stays ON (it must not pause), and hits start once you are in mob range. Survival may snap you
   out if HP drops — that is correct.

## 3. 📈 Mastery (needs a sword)

1. Equip a sword, open 📈 Mastery → paragraph should read `Mastery: <name> n / target`.
2. If it reads `detector offline — retry (mastery not exposed …)`: open the weapon's own mastery display, press
   🔄 Rescan. Still offline ⇒ the game does not expose it for that weapon; nothing is faked.
3. Target 10 above current → 📈 Start Mastery Farm → aura + hover engage; reach target → it stops itself.

## 4. 🎣 Fishing (needs a rod + water)

1. Stand at water with a rod, open 🎣 Fishing → paragraph lists rod + cast path.
2. 🎣 Auto Fish → phase `waiting`, `casts` climbs, prompt or remote fires.
3. Bite → `bites 1` then `reels 1`, phase `collect`, then recast.
4. If `timeouts` climbs while the bobber clearly dips: the live UI names the bite node differently — press
   🔄 Rescan with the fishing UI open and report what the node is called.

## 5. 🤝 Trading (needs a second account)

1. Friend sends a trade request. Open 🤝 Trading → `request open · sender <name>`, `Offered:`/`requested:` counts.
2. Counts 0/0 ⇒ panel names differ in the live UI (guard stays whitelist-only, nothing is guessed).
3. Put the friend in 🤝 Whitelisted Names → ✅ Accept Now accepts; ⛔ Decline Now declines.

## 6. 📜 Quests

1. Accept one chain's first quest **by hand** (e.g. Yama), open 📜 Quests → set 📜 Chain = yama, turn on runner.
2. Board flips ⏳ → ⚔️ (farming, quest `n/m`) → 📤 (turn-in fires) → ✅ when the goal item is in the bag.
3. No tracked quest ⇒ it says `no quest tracked — start the chain at its NPC` — that is the intended refusal.

## 7. 🏴 Raids (needs a chip)

1. With chips, open 🏴 Raids → 🏴 Auto Raid on → phase `entering` → `waves` → `boss` → `idle`.
2. Completion counter +1 when the raid model disappears; collect the reward chest by hand (the pickup is not
   readable client-side and the tab says so).

## 8. 🛟 Survival (do this once, on purpose)

1. Let HP fall to 70 % in the field → snap toward the safe zone / +350 studs, combat pauses, `🛟 Survival` chip.
2. Heal (or wait) → resume at 95 %, combat returns. If it does not resume, note the HP % in the status line.

## Reporting back

For anything that fails, send: the tab name, the exact status/paragraph text, sea + level, executor, and
whether you were on touch or keyboard. That is enough to tell a detector-name mismatch from a logic bug
without a second round trip.
