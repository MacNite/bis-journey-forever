# BiS Journey – Best-in-Slot companion for WoW Forever

**BiS Journey** is a World of Warcraft **Forever** addon (interface 16001) that shows level-60
Best-in-Slot gear for every class and build – the BiS item, two good alternatives and "easy" picks that
are almost as good but much easier to get – and guides you there: which dungeon boss, quest, recipe,
reputation or vendor, how hard it is, what to do next, and what can drop for you in the dungeon you
just entered.

> **Status: feature-complete release candidate for v1.0.** All milestones are implemented and covered by
> headless tests; the in-game verification (see [`docs/FOREVER_CLIENT_NOTES.md`](docs/FOREVER_CLIENT_NOTES.md) §5)
> is pending. About half of the item data is still marked unverified – corrections are welcome.

**Web preview:** browse every BiS list, the loot of each instance and the quests on
<https://macnite.github.io/bis-journey-forever/> (built from the same data, icons and tooltips by Wowhead).

<!-- Screenshots: paperdoll, loot browser, journey, dungeon toast, controller mode (to be added). -->

## Features

* BiS lists for **all classes and builds**, pre-raid and raid phases: BIS + 2 alternatives + easy alternatives per slot
* **Paperdoll view** with your progress per slot, **AtlasLoot-style loot browser**, **Journey** tab with
  the recommended next step, curated routes and easy wins, **tracker** for crafting materials, reputation,
  Reals and the weekly reset
* **Effort rating** for every item (solo quest … raid) and **"next step" planner** (pinned goals first,
  then best upgrade per effort)
* **Dungeon popups**: on entering an instance and before each boss – what can drop for you and your alts
* Simple **onboarding** per character (one or several builds, class pre-selected), dual-spec aware
* **Mouse & keyboard** by default, controller navigation via the **WoW Forever gamepad** (optional ConsolePort bridge)
* **Minimap button** / Addon Compartment / DataBroker, item **tooltip lines**, **loot highlight**,
  **waypoints** (TomTom or built-in)
* **Custom lists**: set any item as *your* BiS / alternative / easy pick, reorder, remove, reset
* **Export / import** strings for custom lists, build selection and pinned goals (with preview)
* English and German

## Installation

1. Download `BisJourney-vX.Y.Z.zip` from the [Releases](https://github.com/MacNite/bis-journey-forever/releases) page
   (not the green "Code → Download ZIP" button – that archive has the wrong folder name).
2. Unzip it into `World of Warcraft/_forever_/Interface/AddOns/` so that you get
   `…/Interface/AddOns/BisJourney/BisJourney.toc`.
3. Start the game (or `/reload`) and type `/bis`.

Development snapshots: every push to `main` builds a preview zip (GitHub Actions → CI → artifacts).

### Installation (Deutsch)

`BisJourney-vX.Y.Z.zip` unter *Releases* herunterladen (nicht „Code → Download ZIP“), nach
`World of Warcraft/_forever_/Interface/AddOns/` entpacken, sodass `AddOns/BisJourney/BisJourney.toc`
existiert, Spiel starten und `/bis` eingeben.

## Commands

| Command | Action |
|---|---|
| `/bis` | open / close the window |
| `/bis next` | show the next recommended step |
| `/bis settings` | open the settings |
| `/bis instance` | show the loot of the current instance |
| `/bis export`, `/bis import` | share custom lists, build selection and pins as text |
| `/bis version` | version and data status |
| `/bis debug` | toggle debug output |

Key bindings (also bindable to gamepad buttons): *Options → Keybindings → AddOns → BiS Journey*.

## The BiS library

All lists live as JSON in [`data/`](data/README.md) (one file per build, shared catalogs for items,
instances, quests, NPCs, factions). `tools/build_data.py` validates them and generates the Lua the addon
loads. Research is done with the prompts in
[`docs/research/CHATGPT_RESEARCH_PROMPTS.md`](docs/research/CHATGPT_RESEARCH_PROMPTS.md); corrections are
welcome – see [`CONTRIBUTING.md`](CONTRIBUTING.md).

The web preview (`web/`) is built from the same library: `python tools/build_site.py` writes `_site/`
(serve it with `python -m http.server -d _site`). Item icon names come from Wowhead Forever's tooltip API
and are kept in `web/icons.json`; refresh them with `python tools/build_site.py --fetch-icons`.
`.github/workflows/pages.yml` deploys the site on every push to `main` that touches the data or the site.

## Development

* Requirements: Python 3.10+ (`pip install jsonschema pytest`), Lua 5.1 + luarocks (`luacheck`, `busted`).
* Checks: `python tools/build_data.py --check`, `python -m pytest -q tools/tests`, `luacheck BisJourney tests`,
  `lua5.1 tests/smoke.lua`, `busted tests/spec`.
* Release: every merged pull request publishes the next minor version automatically (`v0.1.0`, `v0.2.0`, …;
  label `no-release` skips it). Patch / pre-releases: push a tag `vX.Y.Z` → GitHub Actions builds and
  publishes `BisJourney-vX.Y.Z.zip`.
* Implementation is driven by Claude Code using [`CLAUDE.md`](CLAUDE.md) and [`docs/claude/`](docs/claude/);
  product decisions are in [`docs/QUESTIONNAIRE.md`](docs/QUESTIONNAIRE.md).

## License

[GPL-3.0](LICENSE). Bundled libraries in `BisJourney/Libs/` keep their own licenses.
World of Warcraft is a trademark of Blizzard Entertainment; this is an unofficial fan project.


### Forever Beta controller interface

Bind **Open / close BiS Journey** and **Show loot of current instance**
in the game's key bindings. AUTO prefers BiS Journey's native navigation when the Forever Beta controller
interface is enabled; explicit CONSOLEPORT mode uses the optional bridge. `/bis controller` reports
hardware, Beta UI availability, Blizzard focus and actual addon capture independently.
When Blizzard owns a focused native window, BiS Journey yields input and resumes once it closes.
Captured addon windows close at combat start; manually requested loot is queued until safe.
The implementation observes the native focus manager when available without modifying its secure
binding stack. Live Forever Beta controller and taint verification still requires in-client testing.


Dungeon controls after using the instance loot binding:

| Control (Xbox notation) | Action |
|---|---|
| D-pad / left stick | Focus loot and controls |
| LB / RB | Previous / next boss |
| A | Open focused item or activate control |
| X | Pin / unpin the window |
| Y | Reopen the full instance summary |
| B | Close |
| Right stick | Scroll boss summary |

The summary shows relevant item counts per boss without mouse hover. External copy/paste for
import/export still depends on the client or an attached keyboard.
