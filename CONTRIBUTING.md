# Contributing to SpellSmith

## Setup
    git clone https://github.com/Briancoughlin/SpellSmith.git
    cd SpellSmith
    py -3.11 -m pip install --target .deps -r tests/requirements.txt
    git config core.hooksPath .githooks

The last line runs the checks before every commit.

## Project structure
    SpellSmith/      the addon (copy this into Interface\AddOns)
      Core.lua       macro text, DoT timing and list logic; no game calls
      Spells.lua     reads the spellbook
      Macros.lua     saves macros and runs the one-button
      Icons.lua      next-spell icon on the action bar
      Minimap.lua    minimap button
      UI.lua         the window
    tests/           tests and fake game APIs
    tools/           safety scan

## Making changes
1. Fork the repo and create a branch.
2. Write a test first, then the change.
3. Run the checks (see the README).
4. Open a pull request against `main`. `main` accepts changes only that way.

Try window and in-combat changes in game too; the tests cannot see them. See
[docs/testing.md](docs/testing.md).

## Protected files
A pull request that edits `.github/`, `.githooks/` or `tools/` is flagged for a
closer look, because those files control the checks themselves.

## Reporting bugs
Open an issue with what you did, what happened, and any error text.
