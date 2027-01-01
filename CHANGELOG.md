# Changelog

All notable changes to SpellLoom are documented here.
Format follows [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

## [0.3.0] - 2027-01-01

### Changed
- Renamed from SpellSmith to SpellLoom, as another addon already uses that name.
  The commands are now `/spellloom` and `/loom`, and the folder is `AddOns\SpellLoom`.
  Saved macros are pointed at the new name when you log in. To keep your saved list
  and DoT sets, copy `SavedVariables\SpellSmith.lua` in your character's folder to
  `SpellLoom.lua` and change `SpellSmithDB` inside it to `SpellLoomDB`

### Fixed
- The X on the tutorial box now ends the tutorial

## [0.2.0] - 2027-01-01

### Added
- Hover tooltips on every control
- Tutorials for your first macro and for the DoT builder, replayed with the ? button
- "Start again after combat" tick box for Sequence and One-button macros, on by default

### Fixed
- Saving under the name of another saved macro or DoT set now asks first

## [0.1.0] - 2026-12-31

### Added
- Build Simple, Priority, Sequence and One-button macros by clicking spells
- DoT builder with per-DoT durations and filler spells
- Saved DoT sets, listed with your spells
- Next-spell icon on default action bars for one-button macros
- Minimap button, `/spellsmith` and `/smith`
- Tests, safety scan and CI
