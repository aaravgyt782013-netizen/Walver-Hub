# Tests

Two kinds of evidence live here.

1. **`v3.x.x-*.md` — recorded suite evidence.** One file per shipped PR: what the suite checked, the exact
   `ok`/`FAIL` lines, the `fails:` count and the honest limits. This is the record of what was proven.
2. **`LIVE-TEST-PLAN.md` — what to run in a real server.** The mock cannot prove live naming, physics or UI
   node names, so the 🟥 EXPERIMENTAL areas each carry a step there.

**The Python/Lua mock harness itself is not in this repository.** It lived in the build sandbox
(`/tmp/mock/`: `mock.lua` + `test*.py`, Lupa hosting a Lua VM with a synthetic instance tree, a fake
`LocalPlayer` and instrumented remotes). The evidence files quote its output verbatim; re-running it needs
that harness rebuilt. Treat every claim in this repo as **mock-tested only** until `LIVE-TEST-PLAN.md` passes
on a real client.
