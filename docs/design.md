# SpellSmith: design

A new WoW Forever addon (interface 16001). "SpellSmith" is a working name.

## Intent
Build macros by clicking spells instead of typing macro text, including a
one-button macro that walks through a spell order you chose.

## What it does
A window (`/spellsmith`) with your spells on the left and the macro being built
on the right. Click a spell to add it, reorder or remove it, pick a type, name
it, save it, and pick it up to drop on an action bar.

| Type | What a key press does |
|---|---|
| Simple | Casts one spell, with optional Shift-on-self, mouseover, or always-on-self |
| Priority | Several `/cast` lines, tried from the top |
| Sequence | `/castsequence`, which waits on a spell that fails |
| One-button | Moves to the next spell on every press, even if one fails |

## Added on request
- A draggable minimap button that opens the window.
- A polished window: spell search, clear type choice, live preview.
- The action bar button for a one-button macro shows the icon of the spell the
  next press casts. It is drawn over the button (the macro itself cannot change
  in combat) and covers the default action bars only.
- Delete for saved macros (my call), with a second click to confirm. It removes
  the game macro only if SpellSmith made it and it is unchanged.

## DoT builder (added on request)
Pick up to 4 DoTs with how long each lasts, and up to 4 fillers. It writes a
Sequence that recasts each DoT only after its time is up, counting each cast as
its cast time or 1.5s. It estimates; it cannot see the target. A plan over 16
casts is refused.

A DoT set can be saved by name. It is listed with the spells, and clicking it
adds all its casts to the macro (switching Simple or Priority to Sequence).

## Non-goals
Choosing spells from combat state (Forever does not allow it), picking spell
ranks, account-wide macros, replacing MacroMaker.

## Constraints
- Macro text is at most 255 characters, names at most 16. Refuse, never cut.
- Macros and secure buttons cannot be changed in combat.
- Never overwrite a macro SpellSmith did not make.

## Approaches
1. **Ordinary macros only.** Simplest, but no true one-button.
2. **Ordinary macros plus an addon-run button for one-button.** *Chosen.*
   Advances every press; needs an in-game check that Forever allows it.
3. **Extend MacroMaker.** Less UI to build, but the request was a new addon.

## My calls
- Passive and unlearned spells are hidden; each spell is listed once and casts
  its highest rank.
- At most 16 spells per macro.
- Every control has a tooltip. A tutorial walks through one macro on first open, another through the DoT builder the first time its tab is opened; each moves on as steps are done.
- Sequences restart after combat unless "Start again after combat" is unticked (`/castsequence` also on target change).
- Macros are saved per character.

## Tested in game (31 Dec 2026)
A macro can `/click` an addon button that casts a spell directly and changes
spell each press. Macro text on that button does not run when reached from a
macro, so one-button steps are spell names. Not yet checked in combat.
