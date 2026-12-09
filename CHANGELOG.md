# Changelog

All notable changes to this project are documented here. Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
versioning: [SemVer](https://semver.org/) (`v0.x` until feature-complete).

## [Unreleased]

### Added
- Repository skeleton for the WoW Forever addon **BiS Journey** (interface 16001): TOC, key bindings,
  Addon Compartment entry points, `/bis` status command, module lifecycle, event/message bus,
  account-wide SavedVariables with migrations, enUS/deDE locales, documented stub modules for all features.
- JSON BiS library format with JSON Schemas (`data/schema/`), seed data (Resto Shaman draft from the
  maintainer's notes, 27 build stubs, instances/bosses, quests, factions, currencies, weekly checklist,
  shared routes) and the generator/validator `tools/build_data.py` with pytest coverage.
- Headless test harness (WoW API mock, TOC loader, smoke test), luacheck configuration.
- GitHub Actions: CI (data validation, lint, syntax, smoke test, busted, preview zip) and tag-based release zip.
- Documentation: requirements questionnaire, WoW Forever client notes, implementation plan and specs for
  Claude Code, ChatGPT research prompts and example research bundle.
