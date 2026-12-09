# Tests

| What | Where | Run |
|---|---|---|
| Generator / data tests (pytest) | `tools/tests/` | `python -m pytest -q tools/tests` |
| Headless smoke test (loads the whole addon via the TOC with a WoW API mock) | `tests/smoke.lua` | `lua5.1 tests/smoke.lua` |
| Unit tests for Logic modules (busted, Lua 5.1) – from milestone M1 | `tests/spec/*_spec.lua` | `busted tests/spec` |

* `tests/mocks/wow_api.lua` – minimal WoW API mock (`WoWMock.FireEvent(...)`, captured `print` output,
  error collection). Extend it instead of defining ad-hoc globals in specs.
* `tests/harness/load_addon.lua` – `LoadAddon(folder, name)` parses the `.toc` and XML includes exactly like
  the client and calls every file with `(addonName, ns)`.
* Fixture data for unit tests goes to `tests/fixtures/` and must use obviously fake IDs (900001+), never the
  real library (which changes as research progresses).
