# Tests — what is proven, and what is not

Two different kinds of evidence live here. Do not confuse them.

## 1. The headless harness (real, runnable, in this repository)

`Tests/harness/` boots the **real** `Games/BloxFruits.luau` + `Library/H7B.luau` inside a
Roblox-environment stub and drives the UI: it clicks tabs, taps all 310 controls, presses the logo
toggle, empties pages, and can reject properties the way old executors do.

```
python3 -m pip install lupa --break-system-packages     # once
python3 Tests/harness/runner.py                        # all suites
python3 Tests/harness/runner.py ui hostile -v          # subset, with hub log output
```

| Suite | What it proves |
| ----- | -------------- |
| `test_ui.lua` | window builds · 22 tabs · a page is visible at boot · every tab renders through a touch-only input path · tap debounce · logo hides and restores the window · the 1 Hz watchdog restores a hidden page |
| `test_hostile.lua` | same UI survives rejected `AutomaticCanvasSize` / `ScrollBarThickness` / strokes / gradients · rail and pages fall back to plain Frames · broken logo asset still leaves a visible clickable button · 🔧 Repair UI redraws an emptied page |
| `test_clickall.lua` | every tab's every control is tapped: **310 taps, 0 failures** |
| `test_soak.lua` | 106 toggles enabled, loops run 60 simulated seconds: **0 errors** |
| `test_mount.lua` | a protected `CoreGui` cannot swallow the UI: the window mounts through `gethui()` / `PlayerGui`, is really parented and visible, and the watchdog re-parents an orphaned window |

Limits of the harness — it is a stub, not Roblox:
- property types are only checked against a whitelist (`mock.lua`), not the real engine
- no rendering, physics, or network: a remote that fires here proves nothing about the live game
- no executor APIs (`hookmetamethod`, `getcustomasset`, …) — those paths fall back by design
- it cannot tell you whether a feature *works in Blox Fruits*; only that the UI and the code paths
  do not throw.

## 2. Live-client evidence documents (v3.6.0 → v3.11.2)

The per-release `.md` files (e.g. `v3.11.0-Raids.md`, `v3.11.1-Boot-Fix.md`,
`v3.11.2-UI-Robustness.md`) record what a specific build was checked for, how, and by which method —
harness, parse check, or a live client. Read the "verification" section of each before trusting a
number in it.

`LIVE-TEST-PLAN.md` is the ordered checklist to run on a real client; it is still the only way to
verify that Blox Fruits itself behaves (remotes, quests, raids, trading).
