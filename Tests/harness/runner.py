#!/usr/bin/env python3
"""Headless Walver Hub test runner.

Boots the real Games/BloxFruits.luau + Library/H7B.luau inside a Roblox-environment stub
(Tests/harness/mock.lua) and drives the actual UI: tabs are clicked, every control is tapped,
the logo toggle is exercised, and hostile-client faults are injected.

Run from the repository root:

    python3 Tests/harness/runner.py            # all suites
    python3 Tests/harness/runner.py ui hostile # only these suites
    python3 Tests/harness/runner.py ui -v     # with the hub's own log output

Requires: python3 + lupa  (pip install lupa --break-system-packages)
Exit code: 0 = every suite passed, 1 = at least one failure.
"""
import os
import sys

try:
    from lupa import LuaRuntime
except ImportError:
    print("lupa is required: python3 -m pip install lupa --break-system-packages")
    raise SystemExit(2)

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))

SUITES = {
    # name: (file, marker that proves success)
    "ui": ("test_ui.lua", "0 failed"),
    "hostile": ("test_hostile.lua", "0 failed"),
    "clickall": ("test_clickall.lua", "failures: 0"),
    "soak": ("test_soak.lua", "none"),
    "mount": ("test_mount.lua", "0 failed"),
    "safety": ("test_safety.lua", "0 failed"),
    "combat": ("test_combat.lua", "0 failed"),
    "farm": ("test_farm.lua", "0 failed"),
    "utility": ("test_utility.lua", "0 failed"),
    "stress": ("test_stress.lua", "0 failed"),
    "boot": ("test_boot.lua", "0 failed"),
    "bundle": ("test_bundle.lua", "0 failed"),
    "loader": ("test_loader.lua", "0 failed"),
}

ORDER = ["ui", "loader", "boot", "bundle", "hostile", "mount", "safety", "combat", "farm", "utility", "stress", "clickall", "soak"]


def run(name, verbose=False):
    script, marker = SUITES[name]
    path = os.path.join(HERE, script)
    with open(path, "r", encoding="utf-8") as handle:
        source = handle.read()

    lua = LuaRuntime(unpack_returned_tuples=True)
    captured = []

    def emit(text=""):
        captured.append(str(text))
        if verbose:
            print(text)

    lua.globals().print = emit
    os.environ["HUB_ROOT"] = REPO
    os.environ["HARNESS_DIR"] = HERE
    # a test calling os.exit() must not kill the runner process: turn it into a Lua error
    lua.execute('os.exit = function(code) error("__LUA_EXIT__" .. tostring(code or 0), 0) end')

    ok = True
    try:
        lua.execute(source)
    except Exception as error:  # noqa: BLE001 - any Lua error is a failed suite
        ok = False
        captured.append("LUA ERROR: %s" % error)

    body = "\n".join(captured)
    passed = ok and marker in body
    return passed, body


def main(argv):
    verbose = "-v" in argv
    wanted = [a for a in argv[1:] if not a.startswith("-")] or ORDER
    failures = []
    outputs = {}

    for name in wanted:
        if name not in SUITES:
            print("unknown suite: %s (have: %s)" % (name, ", ".join(ORDER)))
            return 2
        passed, body = run(name, verbose=verbose)
        outputs[name] = body
        mark = "PASS" if passed else "FAIL"
        print("[%s] %s" % (mark, name))
        if not passed:
            failures.append(name)

    print()
    for name in wanted:
        print("=== %s ===" % name)
        for line in outputs[name].splitlines():
            if any(key in line for key in ("ok ", "FAIL", "failures:", "failed", "checks,", "enabled ", "tapped ", "LUA ERROR")):
                print("  " + line.strip())

    print()
    if failures:
        print("FAILED: %s" % ", ".join(failures))
        return 1
    print("All %d suite(s) passed." % len(wanted))
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
