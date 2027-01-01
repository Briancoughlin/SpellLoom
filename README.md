# SpellSmith

A World of Warcraft: Forever addon that builds macros by clicking spells,
including a one-button macro and timed DoT sequences.

[![check](https://github.com/Briancoughlin/SpellSmith/actions/workflows/check.yml/badge.svg)](https://github.com/Briancoughlin/SpellSmith/actions/workflows/check.yml)

![The Macro tab with a one-button rotation, and the first-run tutorial below](docs/images/macro-tab.webp)

## Why I built this
I can't code, but I understand code and I understand needs. Writing macros by
hand was an annoyance I wanted gone, and this is something I can now do for
myself without asking someone else to make it. I built it with Claude Code:
I described what I needed, tried it in game and changed it when it didn't work.

## Features
- **Learn as you go.** Short tutorials for your first macro and the DoT builder (replay with **?**) and tooltips on every control.
- **Click to build.** Pick spells from a searchable list; no typing macro text.
- **Four macro types**, saved as ordinary character macros.
- **DoT builder.** Recast each DoT when its time should be up, with fillers between.
- **DoT sets.** Save a DoT setup and drop it into any macro.
- **Next-spell icon** on the action bar for one-button macros.
- **Rank free.** Macros name spells without a rank, so they use your highest.
- **Careful with your macros.** It will not overwrite or delete one it did not make.

## Install
1. Download `SpellSmith-<version>.zip` from the
   [releases page](https://github.com/Briancoughlin/SpellSmith/releases).
2. Unzip it and copy the `SpellSmith` folder into `World of Warcraft\_forever_\Interface\AddOns`.
3. Close WoW completely and reopen it.

Interface version: 16001.

## Use
Open with the minimap button (a book), `/spellsmith` or `/smith`.

1. Type a macro name (up to 16 characters).
2. Choose a type and click spells.
3. Press **Save**, then **Pick up**, and drop it on an action bar. Saving over a
   different saved macro or DoT set takes a second press.

| Type | What a key press does |
|---|---|
| Simple | Casts one spell, with optional Shift, mouseover or self-cast |
| Priority | Tries your spells from the top |
| Sequence | Steps through in order, waiting on a spell that fails |
| One-button | Casts the next spell on every press |

### DoT builder
![The DoT builder tab with its tutorial highlighting the spell list](docs/images/dot-builder.webp)

1. Open the **DoT builder** tab.
2. Add DoTs with how many seconds each lasts, then add fillers.
3. Press **Build sequence**, name it and **Save**.

**Save set** keeps the DoTs and fillers as an entry at the top of the spell
list. Click it on the Macro tab to add its casts.

## Limitations
- WoW does not let an addon choose spells from what is happening in combat.
  Sequences follow an order set in advance.
- The DoT builder counts casts. A resisted DoT, a pause or a target switch puts
  the timing out. DoT durations are typed by you and do not follow new ranks.
- A macro holds 16 casts and 255 characters.
- After a `/reload` in combat, one-button macros wait until combat ends.
- The next-spell icon covers the default action bars only.

## Troubleshooting
| Problem | Try |
|---|---|
| Addon not listed | Restart WoW completely; check the folder is `AddOns\SpellSmith` |
| "did not make" or "changed outside" | Rename your macro, or choose another name |
| Cannot save | Leave combat; check your character macro slots are not full |

## Development
    py -3.11 -m pip install --target .deps -r tests/requirements.txt
    py -3.11 tools/check_safety.py
    py -3.11 tests/test_safety.py
    py -3.11 tests/run.py

See [CONTRIBUTING.md](CONTRIBUTING.md), [docs/testing.md](docs/testing.md),
[docs/design.md](docs/design.md) (which includes how it was built) and [SECURITY.md](SECURITY.md).

## Licence
[MIT](LICENSE)
