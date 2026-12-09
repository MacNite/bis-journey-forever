# Vendored libraries

Libraries are **committed** here (not fetched by a packager) so that both the
release zip and a plain repository checkout load in game.

| Library | Purpose | Upstream | License |
|---|---|---|---|
| LibStub | library versioning | https://www.wowace.com/projects/libstub | Public Domain |
| CallbackHandler-1.0 | callbacks for LDB/LibDBIcon | https://www.wowace.com/projects/callbackhandler | BSD-3-Clause |
| LibDataBroker-1.1 | data broker feed (Titan Panel, ElvUI, Bazooka …) | https://github.com/tekkub/libdatabroker-1-1 | Public Domain / MIT (check upstream) |
| LibDBIcon-1.0 | minimap button compatible with button-bag addons | https://www.wowace.com/projects/libdbicon-1-0 | check upstream before committing |

**Current state (2026-12-09):** no library is vendored yet. LibStub and CallbackHandler-1.0 were reachable
(Ace3 repository) but LibDataBroker-1.1 has no license file upstream and the LibDBIcon-1.0 source was not
reachable from the build environment, so nothing was committed. The addon works without them:
`UI/Minimap.lua` shows a built-in draggable minimap button and uses LibDataBroker / LibDBIcon at runtime
when another addon has already loaded them (LibStub is global). To vendor them, add these files and
uncomment the lines in `embeds.xml`:

```
Libs/LibStub/LibStub.lua
Libs/CallbackHandler-1.0/CallbackHandler-1.0.xml   (+ CallbackHandler-1.0.lua)
Libs/LibDataBroker-1.1/LibDataBroker-1.1.lua
Libs/LibDBIcon-1.0/lib.xml                          (+ LibDBIcon-1.0.lua)
```

Rules:

* Keep each library in its own folder exactly as distributed (`LibStub/LibStub.lua`, …) and add its
  license file next to it.
* Record the exact version/commit you vendored in this table.
* Load order is defined in `embeds.xml`.
* The addon must still work if a library is missing (minimap button falls back to a built-in button,
  see `UI/Minimap.lua`).
* No other libraries without updating `docs/claude/IMPLEMENTATION_PLAN.md` (keep the addon light and
  controller-friendly – no AceGUI).
