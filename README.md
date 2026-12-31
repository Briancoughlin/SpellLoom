# SpellSmith

Build macros for WoW Forever by clicking spells.

## Use
Open with the minimap button, `/spellsmith` or `/smith`. Name the macro, choose
a type, click spells, press **Save**, then **Pick up** and drop it on a bar.

| Type | What a key press does |
|---|---|
| Simple | Casts one spell, with optional Shift, mouseover or self-cast |
| Priority | Tries your spells from the top |
| Sequence | Steps through in order, waiting on a spell that fails |
| One-button | Casts the next spell on every press |

## DoT builder
Open the **DoT builder** tab, add your DoTs with how many seconds each lasts, add
fillers, then **Build sequence**, name it and **Save**. It counts casts, so a
resisted DoT, a pause or a target switch puts the timing out.

**Save set** keeps the DoTs and fillers as an entry at the top of the spell
list. Click it on the Macro tab to add its casts to the macro being built.

A one-button macro cannot change its own icon in combat, so SpellSmith draws
the next spell's icon over it on the default action bars.

## Install
Copy the `SpellSmith` folder into `_forever_\Interface\AddOns`.

## Test
    py -3.11 -m pip install --target .deps -r tests/requirements.txt
    py -3.11 tests/run.py
    py -3.11 tests/test_safety.py

See [SECURITY.md](SECURITY.md) for how changes are checked.
