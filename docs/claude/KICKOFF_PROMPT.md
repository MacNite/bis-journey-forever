# Prompts to drive Claude Code (Claude Opus 5.5)

Copy one of these into a new Claude Code session on this repository. Claude Code automatically reads
`CLAUDE.md`; the prompts point it at the detailed plan.

---

## 1. First implementation session

```text
You are implementing the WoW Forever addon "BiS Journey" in this repository.

1. Read CLAUDE.md, docs/claude/IMPLEMENTATION_PLAN.md, docs/QUESTIONNAIRE.md (Part A is binding,
   Part B defaults apply unless answered), docs/FOREVER_CLIENT_NOTES.md, docs/claude/SPEC_LOGIC.md,
   docs/claude/SPEC_UI_AND_INPUT.md and data/README.md.
2. Run the check list from IMPLEMENTATION_PLAN.md §3 to confirm the skeleton is green.
3. Implement milestone M1 completely (import_bundle.py, DataAPI, Compat, ItemCache, busted setup),
   then M2, following the golden rules (never invent game data, Compat-only API access, secret-value
   safety, controller focus from day one, Lua 5.1, deDE + enUS strings).
4. After each milestone: run all checks, update CHANGELOG.md (Unreleased) and the milestone checklist
   in IMPLEMENTATION_PLAN.md, commit with "feat(M<n>): …" and a short "how to test in game" note, and push.
5. If a product question is not answered by the docs, use the conservative default, put it behind a
   setting if user-visible, and add it to Part B of docs/QUESTIONNAIRE.md.
Stop after M2 and give me: what was done, how to test it in game (step by step), open questions.
```

## 2. Continue with the next milestone

```text
Continue BiS Journey. Read CLAUDE.md and docs/claude/IMPLEMENTATION_PLAN.md, check the milestone
checklist and CHANGELOG.md "Unreleased" to see where we are, re-read docs/QUESTIONNAIRE.md for new
answers, then implement the next unchecked milestone completely (same rules and check list as before).
Stop when it is done and tell me how to test it in game.
```

## 3. Apply in-game verification results (M0)

```text
Here are my results of the in-game checklist from docs/FOREVER_CLIENT_NOTES.md §5:
<paste /dump output and observations>
Record them in §6 of that file, adapt Core/Compat.lua, the specs and tests where reality differs from
the assumptions, run all checks, commit and push.
```

## 4. Import research data

```text
I saved a ChatGPT research bundle as data/inbox/<class>.json. Import it with tools/import_bundle.py
(dry run first and show me the report: added records, conflicts, unresolved items). After I confirm,
run the real import, regenerate the Lua, run all checks, commit ("data: import <class> research") and push.
```

## 5. Bug report from the game

```text
In game I got this error / behaviour:
<paste BugSack/BugGrabber error or describe steps>
Reproduce it in the headless harness or a busted spec if possible, fix it, add a regression test,
run all checks, commit and push.
```

## 6. Release

```text
Prepare release vX.Y.Z of BiS Journey: move CHANGELOG "Unreleased" to the new version, make sure all
checks are green, commit, create the tag vX.Y.Z and push the tag so the release workflow publishes
BisJourney-vX.Y.Z.zip. Tell me the release URL.
```
