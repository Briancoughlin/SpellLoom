# SpellLoom: design

A WoW Forever addon (interface 16001).

## Intent
Build macros by clicking spells instead of typing macro text, including a
one-button macro that walks through a spell order you chose.

## What it does
A window (`/spellloom`) with your spells on the left and the macro being built
on the right. Click a spell to add it, reorder or remove it, pick a type, name
it, save it, and pick it up to drop on an action bar.

| Type | What a key press does |
|---|---|
| Simple | Casts one spell, with optional Shift-on-self, mouseover, or always-on-self |
| Priority | Several `/cast` lines, tried from the top |
| Sequence | `/castsequence`, which waits on a spell that fails |
| One-button | Moves to the next spell on every press, even if one fails |

## Window and controls
- A draggable minimap button that opens the window.
- A polished window: spell search, clear type choice, live preview.
- The action bar button for a one-button macro shows the icon of the spell the
  next press casts. It is drawn over the button (the macro itself cannot change
  in combat) and covers the default action bars only.
- Delete for saved macros, with a second click to confirm. It removes
  the game macro only if SpellLoom made it and it is unchanged.

## DoT builder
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
- Never overwrite a macro SpellLoom did not make.

## Approaches
1. **Ordinary macros only.** Simplest, but no true one-button.
2. **Ordinary macros plus an addon-run button for one-button.** *Chosen.*
   Advances every press; needs an in-game check that Forever allows it.
3. **Extend MacroMaker.** Less UI to build, but the aim was a new addon.

## Decisions
- Passive and unlearned spells are hidden; each spell is listed once and casts
  its highest rank.
- At most 16 spells per macro.
- Every control has a tooltip. A tutorial walks through one macro on first open, another through the DoT builder the first time its tab is opened; each moves on as steps are done.
- Sequences restart after combat unless "Start again after combat" is unticked (`/castsequence` also on target change).
- Macros are saved per character.

## Tested in game (31 Dec 2026)
A macro can `/click` an addon button that casts a spell directly and changes
spell each press. Macro text on that button does not run when reached from a
macro, so one-button steps are spell names. Confirmed working in combat on
1 January 2027.

## How it was built
I can't code. I described what I needed, made the choices and tested it in the
game; Claude Code wrote the code and the tests. This is the short version.

| Step | What happened | The choice |
|---|---|---|
| Start with the need | I wanted macros made by clicking spells, plus something like retail's single button | Build a new addon rather than extend an existing one |
| Prove the risky part first | A throwaway test addon checked whether the game allows a one-button. It failed more than once | Record each step to a file and find out why, before building the window |
| Learn from the failure | Macro text on the addon's button did not run when reached from a macro | Have the button cast the spell directly |
| Make it usable | It needed to feel like a proper addon | Minimap button, searchable spell list, and an icon showing the next spell |
| Work within the limits | I wanted a DoT recast only after it ran out, which the game will not let an addon check | Count casts instead, and say plainly that this is an estimate |
| Use it, then fix it | The DoT builder made the window messy | Give it its own tab, and let DoT setups be saved and reused |
| Think ahead | Learning a new spell rank should not mean rebuilding macros | Name spells without ranks |
| Protect the user | A review found that saving could replace a saved macro without asking | Ask first, with a test to hold it |
| Make it safe to share | Publishing meant other people might suggest changes | Changes only by pull request, with tests and a safety scan |
| Make hidden behaviour visible | Sequences already restarted after combat, but nothing said so | A tick box, on by default |
| Help a new user | Buttons did not explain themselves | Tooltips, and a tutorial that moves on as you do each step, not pages to read |
| Check the name | Another addon turned out to be called SpellSmith, with the same commands | Rename to SpellLoom while few people had it, and carry saved macros across |
| Finish | Play it, release it, show it | Check one-button in combat, then publish 0.2.0 with screenshots |
