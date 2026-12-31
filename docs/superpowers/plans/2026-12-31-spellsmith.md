# SpellSmith Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A WoW Forever addon that builds macros, including a one-button sequence, from spells clicked in a list.

**Architecture:** Pure text-building logic in `Core.lua`, thin wrappers over the game API in `Spells.lua` and `Macros.lua`, and a window in `UI.lua`. The one-button is a hidden secure button that advances its own `macrotext` on each click; an ordinary macro `/click`s it.

**Tech Stack:** Lua 5.1 (WoW Forever, interface 16001). Tests run outside the game with Python 3.11 and `lupa.lua51`.

**Spec:** `docs/superpowers/specs/2026-12-31-spellsmith-design.md`

## Global Constraints
- `## Interface: 16001`; addon folder `SpellSmith`; slash commands `/spellsmith` and `/smith`.
- Macro body at most 255 characters, name 1 to 16. Refuse, never truncate.
- No macro or secure-button changes while `InCombatLockdown()`.
- Never overwrite a macro that is not in `SpellSmithDB.projects`.
- At most 16 spells per macro. Macros are per character.
- Do not touch other addons in the AddOns folder.
- AddOns folder: `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns`
- Work in the session folder; `git init` there before Task 1 and commit locally. Nothing is pushed.

## Review Focus
1. A spell name containing a comma or semicolon would break `/castsequence` (Task 2).
2. A body over 255 characters must be refused with the count (Task 2).
3. A same-named macro made by hand must survive (Task 4).
4. Save pressed, or `/reload` done, in combat (Task 4).
5. Macro slots full: `CreateMacro` fails or returns nil (Task 4).

---

### Task 1: Prove the one-button works in Forever (throwaway)

**Files:** Create `<AddOns>\SpellSmithSpike\SpellSmithSpike.toc` and `Spike.lua`.

**Interfaces:** Produces a yes or no for the advancing-button technique that Task 4 uses.

- [ ] **Step 1: Write the spike**

`SpellSmithSpike.toc`:
```
## Interface: 16001
## Title: SpellSmith Spike (delete me)
Spike.lua
```
`Spike.lua`:
```lua
local b = CreateFrame("Button", "SSSpike", UIParent, "SecureActionButtonTemplate,SecureHandlerBaseTemplate")
b:RegisterForClicks("AnyUp")
b:SetAttribute("useOnKeyDown", false)
b:SetAttribute("type", "macro")
b:SetAttribute("step1", "/dance")
b:SetAttribute("step2", "/wave")
b:SetAttribute("step3", "/cheer")
b:SetAttribute("numsteps", 3)
b:SetAttribute("step", 1)
SecureHandlerWrapScript(b, "OnClick", b, [[
  local step = self:GetAttribute("step")
  self:SetAttribute("macrotext", self:GetAttribute("step" .. step))
  self:SetAttribute("step", step % self:GetAttribute("numsteps") + 1)
]])
```
- [ ] **Step 2: User tests in game**

Restart the game, make a macro containing `/click SSSpike`, put it on a bar.
Pass: presses give dance, wave, cheer, dance, both out of combat and in combat, with no error popup.

- [ ] **Step 3: Record the result, delete the spike folder.** On failure, stop and take the result back to the user before Task 2.

### Task 2: Macro text and draft logic

**Files:** Create `SpellSmith/SpellSmith.toc`, `SpellSmith/Core.lua`, `tests/run.py`, `tests/test_core.lua`.

**Interfaces:** Produces, on the addon table `ns` (`local _, ns = ...`):
- spell = `{id=number, name=string, icon=number}`; kind = `"simple"|"priority"|"sequence"|"onebutton"`; opts = `{shiftSelf=bool, mouseover=bool, selfCast=bool}`
- `ns.Core.Build(kind, spells, opts, buttonName) -> body | nil, err` (`buttonName` used only by `onebutton`)
- `ns.Core.Steps(spells) -> { "<name>", ... }` (the button casts by spell name)
- `ns.Core.ValidateName(name) -> trimmed | nil, err`
- `ns.Core.Add(list, spell) -> bool`, `ns.Core.Remove(list, i)`, `ns.Core.Move(list, i, delta)`

- [ ] **Step 1: Set up the runner.** `tests/run.py` uses `lupa.lua51`, loads `tests/stubs.lua` if present, then each addon file in `.toc` order with `("SpellSmith", ns)` as its varargs (skipping `UI.lua`), then every `tests/test_*.lua`; exits 1 on any failure. Install: `py -3.11 -m pip install --target .deps lupa` (add `.deps/` to `.gitignore`).

- [ ] **Step 2: Write the failing tests** with `A={id=1,name="Alpha",icon=1}`, `B={id=2,name="Beta",icon=2}`:
```lua
eq(Build("simple",{A},{}), "#showtooltip Alpha\n/cast Alpha")
eq(Build("simple",{A},{shiftSelf=true,mouseover=true}),
   "#showtooltip Alpha\n/cast [mod:shift,@player][@mouseover,exists,nodead][] Alpha")
eq(Build("simple",{A},{selfCast=true}), "#showtooltip Alpha\n/cast [@player] Alpha")
eq(Build("priority",{A,B},{}), "#showtooltip\n/cast Alpha\n/cast Beta")
eq(Build("sequence",{A,B},{}), "#showtooltip\n/castsequence reset=combat/target Alpha, Beta")
eq(Build("onebutton",{A,B},{},"SpellSmithSeq1"), "#showtooltip Alpha\n/click SpellSmithSeq1")
fails(Build("simple",{},{}))                 -- "Add a spell first"
fails(Build("simple",{A,B},{}))              -- "Simple takes one spell"
fails(Build("sequence",{{name="A, B"}},{}))  -- error names the spell; same for ";"
fails(Build("priority", sixteenSpellsNamed20Chars,{}))  -- error contains the length and "255"
eq(ValidateName("  Burst "), "Burst"); fails(ValidateName("")); fails(ValidateName(("x"):rep(17)))
-- Add refuses a 17th spell; Move past either end leaves the list unchanged
```
- [ ] **Step 3: Run `py -3.11 tests/run.py`.** Expected: FAIL.
- [ ] **Step 4: Implement `Core.lua`** to the interfaces above.
- [ ] **Step 5: Run again.** Expected: PASS. Commit.

### Task 3: Spell list

**Files:** Create `SpellSmith/Spells.lua`, `tests/stubs.lua`, `tests/test_spells.lua`.

**Interfaces:** Produces `ns.Spells.List() -> { spell, ... }` in spellbook order.

- [ ] **Step 1: Write failing tests** over a stubbed `C_SpellBook` (`GetNumSpellBookSkillLines`, `GetSpellBookSkillLineInfo(i)` giving `itemIndexOffset`, `numSpellBookItems`, `offSpecID`; `GetSpellBookItemInfo(slot, Enum.SpellBookSpellBank.Player)` giving `itemType`, `spellID`, `name`, `iconID`, `isPassive`): passive, `FutureSpell` and off-spec entries are absent; two ranks named "Alpha" give one entry with the later `spellID`; a missing `C_SpellBook` returns `{}`.
- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement `List()`**; keep only `Enum.SpellBookItemType.Spell`.
- [ ] **Step 4: Run tests.** Expected: PASS. Commit.

### Task 4: Saving macros and running the one-button

**Files:** Create `SpellSmith/Macros.lua`, `tests/test_macros.lua`; extend `tests/stubs.lua`; add `## SavedVariablesPerCharacter: SpellSmithDB` to the `.toc`.

**Interfaces:**
- Consumes `ns.Core.Build`, `ns.Core.Steps`, `ns.Core.ValidateName`.
- project = `{name, kind, spells, opts, seq=number?}`; `SpellSmithDB = {projects={[name]=project}, nextSeq=1}`
- Produces `ns.Macros.Save(project) -> true | nil, err` and `ns.Macros.Restore()` (rebuilds every one-button; called at `PLAYER_LOGIN`).

- [ ] **Step 1: Write failing tests**
  - a new save calls `CreateMacro(name, 134400, body, true)` and stores the project
  - saving the same name again calls `EditMacro`, with no second create, and keeps `seq`
  - a hand-made macro of that name: error, no `EditMacro`, body unchanged
  - a stored project whose macro was deleted is created again
  - in combat: error, no API calls; `Restore()` in combat runs on the next `PLAYER_REGEN_ENABLED`
  - `CreateMacro` throwing or returning nil: error mentions slots, project not stored
  - one-button sets `step1..stepN`, `numsteps`, `step=1` on `SpellSmithSeq<seq>`; leaving combat resets `step` to 1; a shorter re-save leaves no stale steps in use
- [ ] **Step 2: Run tests.** Expected: FAIL.
- [ ] **Step 3: Implement.** Button uses `type="spell"` and the wrap snippet sets `spell` (macro text does not run via `/click`); wrap each button only once.
- [ ] **Step 4: Run tests.** Expected: PASS. Commit.

### Task 5: Next-spell icon, minimap button, delete, window and install

Also: `Icons.lua` (`ns.Icons.Refresh()`: overlay on default action bar buttons holding a one-button macro, showing `spells[step].icon`), `Minimap.lua` (`ns.MinimapButton.Offset(angle, radius) -> x, y`; angle saved in `SpellSmithDB.minimapAngle`), `ns.Macros.Delete(name) -> true | nil, err`. Tests first for each, plus a smoke test of the window over widget fakes.

**Files:** Create `SpellSmith/UI.lua`, `README.md`.

**Interfaces:** Consumes everything above. Produces `ns.UI.Toggle()` and the slash commands.

- [ ] **Step 1: Build the window** (`BasicFrameTemplateWithInset`, movable, closes on Escape): scrolling spell list with icons on the left; on the right a name box, four type buttons, the three Simple options (shown for Simple only), the chosen spells with up, down and remove, a live preview with its character count, **Save**, **Pick up** (`PickupMacro(name)`), and a list of saved projects that reloads one for editing. Errors from `Build` or `Save` show in red in the window. Refresh the spell list on `SPELLS_CHANGED`. A saved spell you no longer know is marked in the chosen list.
- [ ] **Step 2: Run `py -3.11 tests/run.py`**, then load `UI.lua` through `luac`-style compile (`lupa` `loadstring`) to catch syntax errors. Expected: PASS.
- [ ] **Step 3: Copy `SpellSmith/` into the AddOns folder.** Stop if a `SpellSmith` folder already exists that this plan did not create.
- [ ] **Step 4: User checks in game:** no Lua errors on login; save one of each type and cast from the bar; a hand-made macro with a clashing name is left alone; `/reload` keeps the one-button working.
- [ ] **Step 5: Commit.**
